"""The museum's long sounds as Ogg Vorbis (owner 2026-12-23: the release's size): python -I tools/museum/sounds_ogg.py
Museum\\loops\\arcade_<id>.wav, Museum\\audio\\room2\\tambopata.wav -> .ogg beside each when it is missing or older; the
museum plays that, the packaging leaves the .wav at home. The rainforest's end is laid over its beginning here (2.5 s:
what room2.gd _build_jungle does with the .wav), so it goes round without a seam.
"""
import glob, os
import numpy as np, soundfile as sf

M = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Museum')
for wav in sorted(glob.glob(os.path.join(M, 'loops', 'arcade_*.wav'))) + [os.path.join(M, 'audio', 'room2', 'tambopata.wav')]:
    ogg = wav[:-4] + '.ogg'
    if not os.path.isfile(wav) or (os.path.isfile(ogg) and os.path.getmtime(ogg) >= os.path.getmtime(wav)): continue
    x, r = sf.read(wav, always_2d=True, dtype='float32')
    if 'tambopata' in wav:
        lap = min(int(r * 2.5), len(x) // 4)
        a = (np.arange(lap) / lap).astype('float32')[:, None]
        x[:lap] = x[:lap] * a + x[len(x) - lap:] * (1 - a)
        x = x[:len(x) - lap]
    with sf.SoundFile(ogg, 'w', r, x.shape[1], format='OGG', subtype='VORBIS', compression_level=0.3) as f:   # (about q 7)
        for i in range(0, len(x), 65536): f.write(x[i:i + 65536])
    y, _ = sf.read(ogg, always_2d=True)
    print('%-22s %5.1f -> %4.1f MB, %d samples (%d)' % (os.path.basename(ogg), os.path.getsize(wav) / 1e6, os.path.getsize(ogg) / 1e6, len(y), len(x)))
