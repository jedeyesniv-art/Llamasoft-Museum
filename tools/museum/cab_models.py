"""The arcade's cabinets (src/museum/arcade.gd): the owner's downloaded models (Sketchfab, CC BY 4.0: their authors
in res/credits.txt), made ready for the museum -> Museum\\models\\arcade\\museum\\<name>.glb. Owner 2026-12-17: "I've
found some arcade machine assets we can use ... I have a polybius and I Robot machine, and maybe we could adapt the
generic arcade_machine.glb to be our Akka cab. I'd like to have the others as nods to Jeff's history too".

  every model   its pictures at most MAX px a side (the museum loads them at run time: Polybius's twelve 4096 x 4096
                pictures alone would be 800 MB of video memory), JPEG where they have no alpha
  arcade_machine.glb   repainted as Akka Arrh's cabinet: its own art (another game's characters) painted over from
                Akka Arrh's Steam art (tools/museum/cab_art.py's: Museum\\art\\cabs) - each face of the cabinet given
                its picture by where it is on the cabinet (the sides, the marquee, the control panel), its screen's
                face black (the museum's screen goes over it), the rest the cabinet's black

The models themselves (Museum\\models\\arcade\\*.glb) are the owner's downloads, as they are; never in git.

    python -I tools/museum/cab_models.py              the arcade's
    python -I tools/museum/cab_models.py sg pocketpc  (2026-12-17) other rooms' downloads, their pictures shrunk the
                                                      same way: Museum\\models\\<folder>\\*.glb -> <folder>\\museum\\
                                                      (sg: Space Giraffe's room, room6.gd; pocketpc: room5.gd)
"""
import io, json, os, struct, sys
import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(ROOT, 'Museum', 'models', 'arcade')
OUT = os.path.join(SRC, 'museum')
ART = os.path.join(ROOT, 'Museum', 'art', 'cabs')
MAX = 1024


# ------------------------------------------------------------------------------------------------ GLB in and out

def load(path):
    b = open(path, 'rb').read()
    n = struct.unpack_from('<I', b, 12)[0]
    j = json.loads(b[20:20 + n])
    o = 20 + n
    bl = struct.unpack_from('<I', b, o)[0]
    return j, b[o + 8:o + 8 + bl]


def save(path, j, views):
    """j with its buffer made again from views (one bytes per bufferView, in order)."""
    blob = bytearray()
    for i, data in enumerate(views):
        while len(blob) % 4: blob.append(0)
        v = j['bufferViews'][i]
        v['byteOffset'] = len(blob)
        v['byteLength'] = len(data)
        v['buffer'] = 0
        blob += data
    while len(blob) % 4: blob.append(0)
    j['buffers'] = [{'byteLength': len(blob)}]
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob))
    out += struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(blob), 0x004E4942) + bytes(blob)
    open(path, 'wb').write(out)


def view_bytes(j, bin_, i):
    v = j['bufferViews'][i]
    o = v.get('byteOffset', 0)
    return bin_[o:o + v['byteLength']]


def accessor(j, bin_, i):
    a = j['accessors'][i]
    v = j['bufferViews'][a['bufferView']]
    comp = {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}[a['componentType']]
    n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    off = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    size = np.dtype(comp).itemsize
    st = v.get('byteStride', 0) or size * n
    return np.ndarray((a['count'], n), dtype=comp, buffer=bin_, offset=off, strides=(st, size)).astype(float)


def node_matrix(nd):
    if 'matrix' in nd: return np.array(nd['matrix']).reshape(4, 4).T
    t, r, s = np.eye(4), np.eye(4), np.eye(4)
    if 'translation' in nd: t[:3, 3] = nd['translation']
    if 'rotation' in nd:
        x, y, z, w = nd['rotation']
        r[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    if 'scale' in nd: s[0, 0], s[1, 1], s[2, 2] = nd['scale']
    return t @ r @ s


def mesh_nodes(j):
    out = []
    def walk(ni, m):
        nd = j['nodes'][ni]
        m = m @ node_matrix(nd)
        if 'mesh' in nd: out.append((nd, m))
        for c in nd.get('children', []): walk(c, m)
    for ni in j['scenes'][j.get('scene', 0)]['nodes']: walk(ni, np.eye(4))
    return out


def material_image(j, name):
    for m in j['materials']:
        if m.get('name') == name:
            return j['textures'][m['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
    raise KeyError(name)


# ------------------------------------------------------------------------------------------------ painting

def cover(im, size):
    w, h = size
    s = max(w / im.width, h / im.height)
    im = im.resize((max(w, round(im.width * s)), max(h, round(im.height * s))), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


def paint(j, bin_, mesh_name, size, colour_at):
    """A new picture (size x size) for the mesh's texture: every texel its triangles cover given colour_at(the
    point on the model, its face's normal) - then spread a few texels past the edges (no seams)."""
    pic = np.zeros((size, size, 3), np.float32)
    done = np.zeros((size, size), bool)
    for nd, m in mesh_nodes(j):
        if nd.get('name') != mesh_name: continue
        for pr in j['meshes'][nd['mesh']]['primitives']:
            pos = accessor(j, bin_, pr['attributes']['POSITION'])
            pos = (np.c_[pos, np.ones(len(pos))] @ m.T)[:, :3]
            uv = accessor(j, bin_, pr['attributes']['TEXCOORD_0']) * size - 0.5
            idx = accessor(j, bin_, pr['indices']).astype(int).reshape(-1, 3)
            for t in idx:
                p, q = pos[t], uv[t]
                n = np.cross(p[1] - p[0], p[2] - p[0])
                if np.linalg.norm(n) < 1e-12: continue
                n /= np.linalg.norm(n)
                x0, y0 = np.floor(q.min(0)).astype(int)
                x1, y1 = np.ceil(q.max(0)).astype(int)
                x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, size - 1), min(y1, size - 1)
                if x1 < x0 or y1 < y0: continue
                gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
                d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
                if abs(d) < 1e-12: continue
                a = ((q[1, 1] - q[2, 1]) * (gx - q[2, 0]) + (q[2, 0] - q[1, 0]) * (gy - q[2, 1])) / d
                b = ((q[2, 1] - q[0, 1]) * (gx - q[2, 0]) + (q[0, 0] - q[2, 0]) * (gy - q[2, 1])) / d
                c = 1 - a - b
                inside = (a >= -1e-4) & (b >= -1e-4) & (c >= -1e-4)
                if not inside.any(): continue
                pts = a[inside, None] * p[0] + b[inside, None] * p[1] + c[inside, None] * p[2]
                pic[gy[inside], gx[inside]] = colour_at(pts, n)
                done[gy[inside], gx[inside]] = True
    for _ in range(4):   # (the edges spread outward: no dark seams where the texture is sampled past them)
        grow = np.zeros_like(done)
        acc = np.zeros_like(pic)
        cnt = np.zeros(done.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            sd = np.roll(done, (dy, dx), (0, 1))
            acc += np.roll(pic, (dy, dx), (0, 1)) * sd[..., None]
            cnt += sd
        grow = ~done & (cnt > 0)
        pic[grow] = acc[grow] / cnt[grow, None]
        done |= grow
    return Image.fromarray(np.clip(pic, 0, 255).astype(np.uint8))


def sampler(img):
    a = np.asarray(img.convert('RGB'), np.float32)
    h, w = a.shape[:2]
    def at(u, v):   # (u, v in 0..1; outside: clamped)
        x = np.clip((u * (w - 1)).round().astype(int), 0, w - 1)
        y = np.clip((v * (h - 1)).round().astype(int), 0, h - 1)
        return a[y, x]
    return at


BODY = np.array([7, 7, 9], np.float32)   # (the cabinet's black)


def akka(j, bin_):
    """arcade_machine.glb as Akka Arrh's cabinet: {image index: new picture}."""
    side_art = Image.open(os.path.join(ART, 'akka_side.png'))
    marquee_art = Image.open(os.path.join(ART, 'akka_marquee.png'))
    # the cabinet, in its own units: 2.42 wide (x -1.351..1.072), 6.83 high (y 0.11..6.944), its front +z
    Z0, Z1, Y0, Y1 = -1.0, 1.646, 0.11, 6.944
    side = sampler(cover(side_art, (round(600 * (Z1 - Z0) / (Y1 - Y0) * 1.5), 900)))
    X0, X1 = -1.351, 1.072
    marquee = sampler(cover(marquee_art, (1024, round(1024 * (6.944 - 6.25) / (X1 - X0)))))
    # the control panel: the hero picture's middle, darkened (a printed panel)
    hero = Image.open(os.path.join(ART, 'akka_marquee.png'))
    PX0, PX1, PZ0, PZ1 = -1.396, 1.117, 0.538, 1.684
    panel = sampler(Image.blend(cover(hero, (1024, round(1024 * (PZ1 - PZ0) / (PX1 - PX0)))),
                                Image.new('RGB', (1024, round(1024 * (PZ1 - PZ0) / (PX1 - PX0)))), 0.45))

    def frontal(p, n):
        out = np.tile(BODY, (len(p), 1))
        if abs(n[0]) > 0.7:   # the sides: the tall picture, its front edge toward the cabinet's front
            u = (Z1 - p[:, 2]) / (Z1 - Z0) if n[0] > 0 else (p[:, 2] - Z0) / (Z1 - Z0)
            return side(u, (Y1 - p[:, 1]) / (Y1 - Y0))
        if n[2] > 0.7 and p[:, 1].mean() > 6.2:   # the marquee
            return marquee((p[:, 0] - X0) / (X1 - X0), (6.944 - p[:, 1]) / (6.944 - 6.25))
        if n[2] > 0.6 and n[1] > 0.3:   # the screen's face: black (the museum's screen over it)
            return np.tile(np.array([2, 2, 2], np.float32), (len(p), 1))
        return out

    def caixa(p, n):
        if n[1] > 0.5:   # the panel's top
            return panel((p[:, 0] - PX0) / (PX1 - PX0), (p[:, 2] - PZ0) / (PZ1 - PZ0))
        return np.tile(BODY, (len(p), 1))

    return {material_image(j, 'ParteFrontal'): paint(j, bin_, 'Cube_0', 1024, frontal),
            material_image(j, 'Caixa'): paint(j, bin_, 'Cube.001_0', 1024, caixa)}


# ------------------------------------------------------------------------------------------------ each model

def make(name, src=SRC, out=OUT):
    j, bin_ = load(os.path.join(src, name))
    views = [view_bytes(j, bin_, i) for i in range(len(j['bufferViews']))]
    new = akka(j, bin_) if name == 'arcade_machine.glb' else {}
    before = after = 0
    for i, im in enumerate(j.get('images', [])):
        vi = im['bufferView']
        before += len(views[vi])
        pic = new.get(i) or Image.open(io.BytesIO(views[vi]))
        pic.load()
        alpha = pic.mode in ('RGBA', 'LA') or (pic.mode == 'P' and 'transparency' in pic.info)
        if max(pic.size) > MAX:
            s = MAX / max(pic.size)
            pic = pic.convert('RGBA' if alpha else 'RGB').resize((round(pic.width * s), round(pic.height * s)), Image.LANCZOS)
        buf = io.BytesIO()
        if alpha:
            pic.convert('RGBA').save(buf, 'PNG', optimize=True)
            im['mimeType'] = 'image/png'
        else:
            pic.convert('RGB').save(buf, 'JPEG', quality=90)
            im['mimeType'] = 'image/jpeg'
        views[vi] = buf.getvalue()
        after += len(views[vi])
    save(os.path.join(out, name), j, views)
    ex = j.get('asset', {}).get('extras', {})
    print('%-36s pictures %5.1f -> %4.1f MB%s   %s, %s' % (name, before / 1e6, after / 1e6, ' (Akka Arrh)' if new else '',
                                                          ex.get('author', '?'), ex.get('license', '?').split(' ')[0]))


if __name__ == '__main__':
    if len(sys.argv) > 1:
        for folder in sys.argv[1:]:
            src = os.path.join(ROOT, 'Museum', 'models', folder)
            out = os.path.join(src, 'museum')
            os.makedirs(out, exist_ok=True)
            for f in sorted(os.listdir(src)):
                if f.endswith('.glb'): make(f, src, out)
            print('->', out)
        sys.exit(0)
    os.makedirs(OUT, exist_ok=True)
    if not os.path.exists(os.path.join(ART, 'akka_side.png')):
        sys.exit('no Akka Arrh art yet: python -I tools/museum/cab_art.py first')
    for f in sorted(os.listdir(SRC)):
        if f.endswith('.glb'): make(f)
    print('->', OUT)
