"""Convert Apple CgBI ("crushed") PNGs to normal RGBA images with Pillow."""
import struct, sys, zlib
from PIL import Image


def load(path):
    data = open(path, 'rb').read()
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    pos, idat, cgbi = 8, b'', False
    while pos < len(data):
        length, kind = struct.unpack('>I4s', data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + length]
        if kind == b'CgBI':
            cgbi = True
        elif kind == b'IHDR':
            w, h, depth, ctype = struct.unpack('>IIBB', body[:10])
        elif kind == b'IDAT':
            idat += body
        pos += 12 + length
    if not cgbi:
        return Image.open(path).convert('RGBA')
    assert depth == 8 and ctype == 6, (depth, ctype)
    raw = zlib.decompress(idat, -15)
    stride, bpp = w * 4, 4
    out, prev = bytearray(), bytearray(stride)
    for y in range(h):
        f = raw[y * (stride + 1)]
        line = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for x in range(stride):
            a = line[x - bpp] if x >= bpp else 0
            b = prev[x]
            c = prev[x - bpp] if x >= bpp else 0
            if f == 1: line[x] = (line[x] + a) & 255
            elif f == 2: line[x] = (line[x] + b) & 255
            elif f == 3: line[x] = (line[x] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        out += line
        prev = line
    # BGRA premultiplied -> RGBA straight
    for i in range(0, len(out), 4):
        bl, g, r, al = out[i:i + 4]
        if al:
            r, g, bl = (min(255, v * 255 // al) for v in (r, g, bl))
        out[i:i + 4] = bytes((r, g, bl, al))
    return Image.frombytes('RGBA', (w, h), bytes(out))


if __name__ == '__main__':
    src, dst = sys.argv[1], sys.argv[2]
    img = load(src)
    print(src, img.size)
    img.save(dst)
