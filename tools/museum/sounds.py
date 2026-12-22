"""The museum's two beds of sound that anyone may use anywhere (owner 2026-12-22: "are there any we can use in any
territory ... if not, could we make our own version of the garden theme and put effects on to get a similar feel?").

    python -I tools/museum/sounds.py [lawn] [jungle]      -> Museum\\audio\\lawn\\country_gardens.ogg
                                                             Museum\\audio\\room2\\tambopata.wav

THE LAWN: "Country Gardens", the English morris tune (traditional: nobody's) in OUR OWN plain setting - the tune over
an oom-pah left hand, thirds and octaves added chorus by chorus. Not Percy Grainger's (in copyright in the UK and
Europe to the end of 2031), nor anything from it. Played on the VSCO 2 Community Edition's upright piano (Versilian
Studios / Simon Dalzell, CC0), then put on an old record: one ear, a horn's narrow band, the turntable's slow wow,
its hiss and its crackle. (Before it: Alta Hill's 1922 Edison of Grainger's setting, kept in quarantine\\.)

THE JUNGLE: 75 seconds of "Rainforest atmosphere", Tambopata National Reserve, Peru, recorded by Thijs Geritz (2018;
radio aporee / archive.org aporee_40905_46690, public domain mark), its rumble cut and its level brought to the old
bed's. (room2.gd fades its end into its start.)

What they are made from: quarantine\\museum-audio\\vsco2-upright (github.com/sgossner/VSCO-2-CE, Keys/Upright Piano) and
quarantine\\museum-audio\\tambopata\\tambopata.ogg.
"""
import os, sys
from math import gcd
import numpy as np
import soundfile as sf
from scipy import signal

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
Q = os.path.join(ROOT, "quarantine", "museum-audio")
RATE = 44100
BEAT = 60 / 106.0          # the crotchet: an easy dancing pace
KEY = -2                   # written in G, sounding in F
rng = np.random.default_rng(1985)

N = {"G": 67, "A": 69, "B": 71, "c": 72, "d": 74, "e": 76, "f": 78, "g": 79, "a": 81}   # (f: F sharp)
# The tune, in quavers (note, length): two strains of 4 and 8 bars.
A1 = "g1 g.5 f.5 e1 e1 d.5 e.5 d.5 c.5 B1 B.5 c.5 d1 G1 A1 c1 B1.5 A.5 G2"
A2 = "G1 c1 c1 e1 d.5 e.5 d.5 c.5 B1 B.5 c.5 d1 G1 A1 c1 B1.5 A.5 G2"
B1 = ("g1 g.5 e.5 f.5 e.5 d1 g1 g.5 e.5 f.5 e.5 d1 g1 g.5 f.5 e1 a.5 g.5 f1 e1 d1 B.5 c.5 "
      "d1 g.5 f.5 e1 e1 d.5 e.5 d.5 c.5 B1 B.5 c.5 d1 G1 A1 c1 B1.5 A.5 G2")
# Ours, a chord a beat.
HA1 = "G C G G G D7 G G"
HA2 = "C C G G G D7 G G"
HB = "G D Em D G A7 D D7 G C G Em G D7 G G"
CHORDS = {"G": (43, (59, 62, 67)), "C": (48, (60, 64, 67)), "D": (50, (57, 62, 66)), "D7": (50, (60, 62, 66)),
          "Em": (52, (59, 64, 67)), "A7": (45, (61, 64, 67))}
SCALE = (0, 2, 4, 6, 7, 9, 11)   # (G major's notes, from C)


def third_below(m):
    n, k = m - 1, 0
    while k < 2:
        if n % 12 in SCALE: k += 1
        if k < 2: n -= 1
    return n


def sample(cache, layer, i):
    if (layer, i) not in cache:
        x, r = sf.read(os.path.join(Q, "vsco2-upright", "Player_dyn%d_rr1_%03d.wav" % (layer, i)), always_2d=True)
        x = x.mean(1)
        on = np.argmax(np.abs(x) > 0.02 * np.abs(x).max())
        cache[layer, i] = (x[max(0, on - 60):], r)
    return cache[layer, i]


def play():
    notes = []             # (time, midi, how long it sounds, how hard 0..1)
    t = 0.0

    def strain(tune, chords, style, rit=False):
        nonlocal t
        lengths = [(N[w[0]], float(w[1:])) for w in tune.split()]
        beats = chords.split()
        ends = np.cumsum([0.0] + [BEAT * (1 + (0.09 * max(0, i - len(beats) + 5) ** 1.5 if rit else 0)) for i in range(len(beats))])
        at = lambda q: t + float(np.interp(q / 2, np.arange(len(ends)), ends))   # quavers -> seconds
        hard, up, thirds, octave, left = style
        q = 0.0
        for m, n in lengths:
            v = hard * (1.0 if q % 2 == 0 else 0.86) * (0.92 if n < 1 else 1.0)
            for off, k in [(up, 1.0)] + ([(up + third_below(m) - m, 0.6)] if thirds and n >= 1 else []) + ([(up + 12, 0.75)] if octave else []):
                notes.append((at(q), m + off, (at(q + n) - at(q)) * (0.96 if n >= 1 else 1.05), v * k))
            q += n
        for b, name in enumerate(beats):
            bass, chord = CHORDS[name]
            low = bass if b % 2 == 0 or beats[b - 1] != name else bass - 5 if bass >= 48 else bass + 7   # (the fifth, on a chord held)
            notes.append((at(b * 2), low, BEAT * 0.55, hard * 0.72))
            if left == 2: notes.append((at(b * 2), low - 12, BEAT * 0.55, hard * 0.5))
            if not (rit and b == len(beats) - 1):
                for c in chord: notes.append((at(b * 2 + 1), c, BEAT * 0.33, hard * 0.42))
        t += ends[-1]

    #            hard  up  thirds octave left
    plain =     (0.55, 0, False, False, 1)
    sweet =     (0.58, 0, True, False, 1)
    bright =    (0.72, 0, False, True, 1)
    musicbox =  (0.34, 12, False, False, 1)
    full =      (0.88, 0, True, True, 2)
    for style in (plain, sweet, bright, musicbox, sweet, full):
        strain(A1, HA1, style)
        strain(A2, HA2, style)
        strain(B1, HB, style)
        if style in (sweet, full): strain(B1, HB, style)
    strain(A1, HA1, musicbox)
    strain(A2, HA2, full, rit=True)
    for m in (31, 43, 59, 62, 67, 71, 79): notes.append((t, m, 2.6, 0.8))
    t += 3.0

    out = np.zeros(int((t + 3.0) * RATE))
    cache = {}
    for at, m, long, v in notes:
        m += KEY
        i = int(np.clip(2 * round((m - 21) / 4), 0, 42))   # (every second sample is there: a key at most two semitones off)
        layer = 1 if v < 0.36 else 2 if v < 0.68 else 3
        x, r = sample(cache, layer, i)
        step = r / RATE * 2 ** ((m - (21 + 2 * i)) / 12)
        n = int((long + 0.35) * RATE)
        y = np.interp(np.arange(n) * step, np.arange(len(x)), x, right=0.0)
        damp = np.ones(n)
        k = int(long * RATE)
        damp[k:] = np.exp(-np.arange(n - k) / (0.055 * RATE))
        y *= damp / LOUD[layer] * v ** 1.4
        a = int(max(0.0, at + 0.05 + rng.normal(0, 0.006)) * RATE)
        out[a:a + n] += y[:len(out) - a]
    return out


LOUD = {}


def old_record(x):
    n = len(x)
    s = np.arange(n) / RATE
    # the turntable: 78 a minute, a hair off centre, and slower drift
    wow = 0.0011 * np.sin(2 * np.pi * 1.3 * s) / (2 * np.pi * 1.3) + 0.0016 * np.sin(2 * np.pi * 0.31 * s + 1) / (2 * np.pi * 0.31)
    x = np.interp(s + wow, s, x)
    x = signal.sosfilt(signal.butter(3, [170, 4300], "band", fs=RATE, output="sos"), x)
    for f, q, g in ((620, 1.6, 0.35), (1450, 2.2, 0.45), (2700, 2.5, 0.3)):   # (the horn's own voice)
        b, a = signal.iirpeak(f, q, fs=RATE)
        x = x + g * signal.lfilter(b, a, x)
    x /= np.percentile(np.abs(x), 99.9)
    x = np.tanh(1.15 * x) / np.tanh(1.15)
    room = rng.normal(0, 1, int(0.5 * RATE)) * np.exp(-np.arange(int(0.5 * RATE)) / (0.09 * RATE))
    x = x + 0.10 * signal.fftconvolve(x, room / np.sqrt((room ** 2).sum()))[:n]
    turn = 1 + 0.35 * np.sin(2 * np.pi * 1.3 * s)
    hiss = signal.sosfilt(signal.butter(1, [500, 5200], "band", fs=RATE, output="sos"), rng.normal(0, 1, n))
    hiss *= 0.011 / hiss.std() * turn
    tick = np.zeros(n)
    k = rng.integers(0, n, int(n / RATE * 9))
    tick[k] = rng.lognormal(-0.3, 0.8, len(k)) * rng.choice([-1, 1], len(k))
    tick = signal.sosfilt(signal.butter(2, [900, 6000], "band", fs=RATE, output="sos"), tick)
    tick = 0.16 * tick / np.abs(tick).max()
    return x * 0.8 + hiss + tick


def lawn():
    for layer in (1, 2, 3):   # (each layer's loudness, by its middle keys: how hard is ours to say)
        c = {}
        LOUD[layer] = np.mean([np.abs(sample(c, layer, i)[0]).max() for i in range(16, 28, 4)])
    y = old_record(play())
    f = int(0.4 * RATE)
    y[:f] *= np.linspace(0, 1, f); y[-f:] *= np.linspace(1, 0, f)
    ref = 10 ** (-20.0 / 20)
    y *= ref / np.sqrt((y ** 2).mean())
    y *= min(1.0, 0.95 / np.abs(y).max())
    out = os.path.join(ROOT, "Museum", "audio", "lawn", "country_gardens.ogg")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with sf.SoundFile(out, "w", RATE, 1, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(y), 65536): f.write(y[i:i + 65536])   # (libsndfile's Vorbis: in pieces)
    print("lawn: %.1f s, %.1f dB, peak %.2f -> %s" % (len(y) / RATE, 20 * np.log10(np.sqrt((y ** 2).mean())), np.abs(y).max(), out))


def jungle():
    x, r = sf.read(os.path.join(Q, "tambopata", "tambopata.ogg"), start=320 * RATE, frames=75 * RATE, always_2d=True)
    assert r == RATE
    x = signal.sosfiltfilt(signal.butter(2, 90, "high", fs=r, output="sos"), x, axis=0)
    x *= 10 ** (-28.8 / 20) / np.sqrt((x.mean(1) ** 2).mean())   # (the old bed's level)
    x = np.tanh(x)
    out = os.path.join(ROOT, "Museum", "audio", "room2", "tambopata.wav")
    sf.write(out, x, r, subtype="PCM_16")
    print("jungle: %.1f s, peak %.2f -> %s" % (len(x) / r, np.abs(x).max(), out))


if __name__ == "__main__":
    want = sys.argv[1:] or ["lawn", "jungle"]
    if "lawn" in want: lawn()
    if "jungle" in want: jungle()
