# trailer.py - THE TRAILER'S CUT: the takes of src/museum/trailer.gd (4K, NV12) laid on TxK's "Ginswigger" (Barry
# Island), cut on its bars; captions and the title in the key art's letters.
#   python tools/museum/trailer.py --takes=DIR --music=WAV --ffmpeg=EXE --out=FILE.mp4 [--sheet=F.jpg]
#   (needs numpy + Pillow; the music: musicbox --album=txk --track=18 --out=WAV)
import os, subprocess, sys
import numpy as np
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.dont_write_bytecode = True
import steam_art as art

W, H, FPS = 3840, 2160, 60
BAR = 240 / 138.67
START = 8 * BAR + 0.02      # into the music: 16 bars before its lift (bar 24)
DROP = round(16 * BAR * FPS)
END = 60 * FPS
SIZE = W * H * 3 // 2
# the take, its first frame, bars long, a caption
CUT = [('lab', 246, 5, None),
       ('hall', 0, 3, '40 YEARS OF LLAMASOFT'),
       ('wall', 0, 1.5, 'WALK UP AND PLAY'),
       ('sheep', 0, 1.5, None),
       ('bend', 0, 1, None),
       ('plaza', 0, 1.5, None),
       ('bed', 0, 1, None),
       ('stairs', 0, 3.5, None),          # (1.5 bars in: the top of the stairs, the drop)
       ('zone', 0, 2.5, None),
       ('tube', 0, 2.5, 'WALK THROUGH THE LIGHTSYNTHS'),
       ('cat', 0, 2, None),
       ('arcade', 0, 1.5, None),
       ('goat', 0, 2, 'STAND INSIDE THE VR GAMES'),
       ('moose', 0, 1.5, None),
       ('synth', 0, 2, None),
       ('TITLE', 0, None, None)]          # (to the end)


def planes(rgb):
    """An RGB picture (0..255, even sizes) as BT.709 limited luma and (half size) interleaved chroma, floats."""
    c = rgb.astype(np.float32) / 255
    y = c @ np.array([.2126, .7152, .0722], np.float32)
    h = c.reshape(c.shape[0] // 2, 2, c.shape[1] // 2, 2, 3).mean((1, 3))
    hy = h @ np.array([.2126, .7152, .0722], np.float32)
    return 16 + 219 * y, np.stack([128 + 224 * (h[..., 2] - hy) / 1.8556, 128 + 224 * (h[..., 0] - hy) / 1.5748], -1)


def letters(text, px):
    cells = art.text_cells(text)
    g = art.Grid(len(cells[0]) + 2, 9)
    g.put(cells, 1, 1)
    im = np.asarray(g.render(px, field=False)).astype(np.float32)
    return im[..., :3], im[..., 3:] / 255


class Caption:
    def __init__(self, text, px=18):
        rgb, a = letters(text, px)
        sh = np.zeros_like(a)
        sh[px // 3:, px // 3:] = a[:-(px // 3), :-(px // 3)]
        self.a, self.s = a[..., 0], np.maximum(a, sh * 0.75)[..., 0]      # (the letters; with their shadow)
        half = lambda m: m.reshape(m.shape[0] // 2, 2, -1, 2).mean((1, 3))[..., None]
        self.ah, self.sh = half(self.a), half(self.s)
        self.y, self.uv = planes(np.where(a > 0, rgb, np.array(art.INK, np.float32)))
        self.at = 1860, (W - self.a.shape[1]) // 4 * 2

    def lay(self, Y, UV, k):
        r, c = self.at
        h, w = self.a.shape
        p = Y[r:r + h, c:c + w]
        s, a = self.s * k, self.a * k
        p[:] = np.clip((p * (1 - s) + 16 * (s - a)) + self.y * a, 16, 235).astype(np.uint8)
        q = UV[r // 2:(r + h) // 2, c // 2:(c + w) // 2]
        s, a = self.sh * k, self.ah * k
        q[:] = np.clip(q * (1 - s) + 128 * (s - a) + self.uv * a, 16, 240).astype(np.uint8)


def title():
    img = np.asarray(art.compose(274, 154, 'museum', 3, 2, top=11).render(14, out_w=W, out_h=H).convert('RGB')).astype(np.float32).copy()
    for text, y, px in (('AN UNOFFICIAL ARCHIVAL PROJECT', 1770, 10), ('MUSIC: GINSWIGGER BY BARRY ISLAND', 1910, 10)):
        rgb, a = letters(text, px)
        x = (W - rgb.shape[1]) // 2
        p = img[y:y + rgb.shape[0], x:x + rgb.shape[1]]
        p[:] = p * (1 - a) + rgb * a
    return planes(img)


def thumb(Y, UV):
    y = (Y[4::10, 4::10].astype(np.float32) - 16) / 219
    uv = (UV[2::5, 2::5].astype(np.float32) - 128) / 224
    r, b = y + 1.5748 * uv[..., 1], y + 1.8556 * uv[..., 0]
    g = (y - .2126 * r - .0722 * b) / .7152
    return Image.fromarray((np.clip(np.stack([r, g, b], -1), 0, 1) * 255).astype(np.uint8))


def main():
    o = dict(a[2:].split('=', 1) for a in sys.argv[1:])
    secs = END / FPS
    enc = subprocess.Popen([o['ffmpeg'], '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'nv12', '-colorspace', 'bt709', '-color_range', 'tv',
        '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-ss', f'{START:.4f}', '-i', o['music'], '-map', '0:v', '-map', '1:a', '-t', str(secs),
        '-af', f'afade=t=in:d=0.02,volume=-1.5dB,alimiter=limit=0.8:level=false,afade=t=out:st={secs - 2.5}:d=2.5', '-ar', '48000',
        '-c:v', 'h264_nvenc', '-preset', 'p5', '-profile:v', 'high', '-rc', 'vbr', '-cq', '21', '-b:v', '0', '-maxrate', '90M', '-bufsize', '180M',
        '-g', '30', '-pix_fmt', 'nv12', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv',
        '-c:a', 'aac', '-b:a', '320k', '-movflags', '+faststart', o['out']], stdin=subprocess.PIPE)
    n, bars, thumbs = 0, 0.0, []
    for name, first, long, text in CUT:
        bars += long or 0
        count = (END if long is None else round(bars * BAR * FPS)) - n
        card = title() if name == 'TITLE' else None
        if card is None:
            f = open(os.path.join(o['takes'], name + '.nv12'), 'rb')
            have = os.path.getsize(f.name) // SIZE
            assert have >= first + count, f'{name}: {have} frames, {first + count} wanted'
            f.seek(first * SIZE)
        cap = Caption(text) if text else None
        print(f'{n / FPS:6.2f} s  {name} {count / FPS:.2f} s')
        for i in range(count):
            if card is not None:
                if i <= 10:
                    k = min(1.0, (i + 1) / 10)
                    pic = np.concatenate([(16 + (card[0] - 16) * k).reshape(-1), (128 + (card[1] - 128) * k).reshape(-1)]).round().astype(np.uint8)
            else:
                pic = np.frombuffer(bytearray(f.read(SIZE)), np.uint8)
            Y, UV = pic[:W * H].reshape(H, W), pic[W * H:].reshape(H // 2, W // 2, 2)
            if n + i < 24:                       # (up from black)
                k = (n + i) / 24
                Y[:] = (16 + (Y - 16.0) * k).astype(np.uint8)
                UV[:] = (128 + (UV - 128.0) * k).astype(np.uint8)
            since = n + i - DROP
            if 0 <= since < 10: Y[:] = np.minimum(Y.astype(np.int16) + (10 - since) * 7, 235).astype(np.uint8)   # (the drop: a small flash)
            if cap:
                k = min(1.0, max(0.0, (i - 10) / 10), max(0.0, (count - 8 - i) / 10))
                if k > 0: cap.lay(Y, UV, k)
            enc.stdin.write(pic)
            if 'sheet' in o and i in (count // 6, count // 2, count * 5 // 6): thumbs.append(thumb(Y, UV))
        n += count
    enc.stdin.close()
    assert enc.wait() == 0
    if thumbs:
        s = Image.new('RGB', (6 * 384, 216 * ((len(thumbs) + 5) // 6)))
        for i, t in enumerate(thumbs): s.paste(t, (i % 6 * 384, i // 6 * 216))
        s.save(o['sheet'], quality=88)
    print('%d frames, %.2f s: %s' % (n, n / FPS, o['out']))


if __name__ == '__main__': main()
