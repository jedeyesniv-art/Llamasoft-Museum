"""The museum's films of the games' own pixels, made from the recorded takes (src/museum/record_session.gd).

  python -I tools/museum/film_pack.py [game id ...]      (none: every take newer than its film)
        [--takes=DIR] [--out=DIR]                        (Museum\\film\\takes -> Museum\\loops)

<game>.take + <game>.wav -> <game>.film (src/museum/raw_film.gd plays it) + <game>.film.ogg. Nothing is lost: each
picture is checked against the take's. The takes are the masters - kept, never shipped (Museum\\film is left out).

.film, little endian: "LFLM", u32 version 2, f32 frames a second, u32 frames, u32 pictures, u32 pieces, u32 shapes,
frames x u32 (each frame's picture), pictures x u32 (each one's shape), (pieces + 1) x u32 (each piece's first picture),
(pieces + 1) x u64 (where each starts), the shapes (u32 w, u32 h, u32 n + n x f32: the look, src/exhibit.h SendRaw), the
pieces: their pictures' RGBA bytes one after another, zstd.
"""
import os
import struct
import sys
from compression import zstd

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PIECE = 6_000_000     # bytes unpacked, about: a quarter of a second of a C64 picture


def pack(take, wav, out):
    b = open(take, 'rb').read()
    assert b[:4] == b'LTAK', take
    u32 = lambda n, p: struct.unpack_from(f'<{n}I', b, p)
    ver, = u32(1, 4)
    if ver == 1:      # (the first trial's: one shape)
        w, h = u32(2, 8)
        fps, = struct.unpack_from('<f', b, 16)
        frames, pics, nl = u32(3, 20)
        shapes = [(w, h, b[32:32 + nl * 4])]
        p = 32 + nl * 4
        of = b[p:p + frames * 4]
        p += frames * 4
        shape_of = (0,) * pics
    else:
        fps, = struct.unpack_from('<f', b, 8)
        frames, pics, ns = u32(3, 12)
        p = 24
        of = b[p:p + frames * 4]
        p += frames * 4
        shape_of = u32(pics, p)
        p += pics * 4
        shapes = []
        for _ in range(ns):
            w, h, nl = u32(3, p)
            shapes.append((w, h, b[p + 12:p + 12 + nl * 4]))
            p += 12 + nl * 4
    pieces, first, whole = [], [0], []
    opts = {zstd.CompressionParameter.compression_level: 19, zstd.CompressionParameter.window_log: 24}

    def close(upto):
        if whole:
            raw = b''.join(whole)
            pieces.append(zstd.compress(raw, options=opts))
            assert zstd.decompress(pieces[-1]) == raw
            first.append(upto)
            whole.clear()
    for i in range(pics):
        n, = u32(1, p)
        raw = zstd.decompress(b[p + 4:p + 4 + n])
        p += 4 + n
        w, h, _ = shapes[shape_of[i]]
        assert len(raw) == w * h * 4
        if whole and sum(map(len, whole)) + len(raw) > PIECE:
            close(i)
        whole.append(raw)
    close(pics)
    looks = b''.join(struct.pack('<III', w, h, len(lk) // 4) + lk for w, h, lk in shapes)
    head = (b'LFLM' + struct.pack('<IfIIII', 2, fps, frames, pics, len(pieces), len(shapes)) + of +
            struct.pack(f'<{pics}I', *shape_of) + struct.pack(f'<{len(first)}I', *first))
    at = [len(head) + 8 * len(first) + len(looks)]
    for z in pieces:
        at.append(at[-1] + len(z))
    with open(out + '.new', 'wb') as f:
        f.write(head + struct.pack(f'<{len(at)}Q', *at) + looks + b''.join(pieces))
    os.replace(out + '.new', out)
    import soundfile as sf
    x, r = sf.read(wav, always_2d=True)
    want = round(frames / fps * r)      # (as long as the film: the two loop together)
    x = x[:want]
    with sf.SoundFile(out + '.ogg', 'w', r, 2, format='OGG', subtype='VORBIS') as s:
        for i in range(0, len(x), 48000):   # (libsndfile falls over on a long Vorbis write in one piece)
            s.write(x[i:i + 48000])
    secs = frames / fps
    print(f'{os.path.basename(out)}: {secs:.0f} s, {pics} pictures in {len(shapes)} shapes, {os.path.getsize(out) / 1e6:.2f} MB '
          f'({os.path.getsize(out) / 1e6 * 60 / secs:.1f} a minute), sound {os.path.getsize(out + ".ogg") / 1e6:.2f}')


def main():
    takes, out, names = os.path.join(ROOT, 'Museum', 'film', 'takes'), os.path.join(ROOT, 'Museum', 'loops'), []
    for a in sys.argv[1:]:
        if a.startswith('--takes='):
            takes = a[8:]
        elif a.startswith('--out='):
            out = a[6:]
        else:
            names.append(a)
    os.makedirs(out, exist_ok=True)
    for f in sorted(os.listdir(takes)):
        g, e = os.path.splitext(f)
        if e != '.take' or (names and g not in names):
            continue
        film = os.path.join(out, g + '.film')
        if not names and os.path.exists(film) and os.path.getmtime(film) >= os.path.getmtime(os.path.join(takes, f)):
            continue
        pack(os.path.join(takes, f), os.path.join(takes, g + '.wav'), film)
    return 0


if __name__ == '__main__':
    sys.exit(main())
