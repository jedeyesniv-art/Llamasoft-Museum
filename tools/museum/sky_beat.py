"""The beat the bedroom's sky dances to: Museum\\sky_beat.wav.

Trip-A-Tron in the sky outside the bedroom window (src/museum/room3.gd) is played by its own performer - the
Lightsynth Collection's music mode (src/lightsynth/tripatron/CLAUDE.md "Music": a conductor of moods and sections, the
light's gestures, the composer of lasers, starfields and patterns). That performer listens; nobody in the museum hears
this file. So it is written for the conductor's ears, not ours: sections that differ in tempo, weight and brightness
(calm, groove, build, peak, breakdown, a drop), so the show keeps changing for its five minutes - after which the
museum starts Trip-A-Tron afresh, and it performs differently (its seeds come from the clock).

    python -I tools/museum/sky_beat.py            -> Museum\\sky_beat.wav (22.05 kHz, mono, 16 bit, ~13 MB)
"""
import os
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RATE = 22050

# (bars, bpm, kick, bass, arp, hats, lift): each 0..1; kick 0.5 = on 1 and 3 only; lift = a rise through the section
SECTIONS = [
    (4, 96, 0.0, 0.3, 0.5, 0.0, 0.0),    # calm: a tone and a slow arpeggio
    (8, 96, 0.5, 0.6, 0.5, 0.2, 0.0),    # the beat comes in, half time
    (8, 120, 1.0, 0.8, 0.6, 0.5, 0.0),   # groove
    (8, 120, 1.0, 0.8, 0.9, 0.7, 1.0),   # build
    (16, 128, 1.0, 1.0, 1.0, 1.0, 0.0),  # peak
    (4, 128, 0.0, 0.2, 0.7, 0.0, 0.0),   # breakdown
    (4, 128, 0.0, 0.3, 0.8, 0.4, 1.0),   # ... rising
    (16, 132, 1.0, 1.0, 1.0, 1.0, 0.0),  # the drop
    (8, 110, 1.0, 0.7, 0.4, 0.3, 0.0),   # groove, lighter
    (8, 110, 0.5, 0.5, 0.8, 0.6, 1.0),   # build
    (16, 126, 1.0, 1.0, 0.9, 0.9, 0.0),  # peak
    (8, 100, 0.5, 0.5, 0.5, 0.2, 0.0),   # winding down
    (8, 124, 1.0, 0.9, 0.8, 0.8, 1.0),   # once more
    (16, 134, 1.0, 1.0, 1.0, 1.0, 0.0),  # the last peak
    (4, 90, 0.0, 0.3, 0.5, 0.0, 0.0),    # out
]
SCALE = [0, 3, 5, 7, 10, 12, 15, 17]   # a minor pentatonic, two octaves


def section(bars, bpm, kick, bass, arp, hats, lift, rng, root):
    beat = 60.0 / bpm
    n = int(bars * 4 * beat * RATE)
    t = np.arange(n) / RATE
    rise = 1.0 + lift * (t / t[-1] - 1.0) * 0.6          # (a lifting section starts at 40% and climbs)
    out = np.zeros(n)
    tb = t % beat                                         # time into the beat
    nb = (t / beat).astype(int)                           # the beat's number
    if kick > 0:
        on = np.ones(n) if kick > 0.75 else (nb % 2 == 0)
        out += np.sin(2 * np.pi * (48 + 60 * np.exp(-tb * 30)) * tb) * np.exp(-tb * 14) * 0.9 * on
    if bass > 0:
        note = root * 0.5 * 2 ** (np.array([0, 0, 3, 5])[(nb // 4) % 4] / 12.0)
        off = (tb - beat / 2) % beat                      # the bass on the off-beat
        out += np.sign(np.sin(2 * np.pi * note * t)) * np.exp(-off * 6) * 0.22 * bass * rise
    if arp > 0:
        step = beat / 4
        ns = (t / step).astype(int)
        pick = rng.integers(0, len(SCALE), size=ns.max() + 1)
        for bar in range(0, len(pick), 16):               # the bar's figure, repeated every half bar
            pick[bar + 8:bar + 16] = pick[bar:bar + 8][:len(pick[bar + 8:bar + 16])]
        freq = root * 2 * 2 ** (np.array(SCALE)[pick[ns]] / 12.0)
        ts = t % step
        out += np.sin(2 * np.pi * freq * ts) * np.exp(-ts * 9) * 0.3 * arp * rise
    if hats > 0:
        step = beat / 2
        ts = (t - beat / 4) % step
        out += rng.standard_normal(n) * np.exp(-ts * 60) * 0.25 * hats * rise
    fade = int(0.02 * RATE)                               # no click at the joins
    out[:fade] *= np.linspace(0, 1, fade)
    out[-fade:] *= np.linspace(1, 0, fade)
    return out


def main():
    rng = np.random.default_rng(1988)                     # (Trip-A-Tron's year)
    parts = []
    for i, s in enumerate(SECTIONS):
        parts.append(section(*s, rng, 110.0 * 2 ** ((0, 0, 5, 3)[i % 4] / 12.0)))
    track = np.concatenate(parts)
    track = np.tanh(track * 1.2) * 0.9
    out = os.path.join(ROOT, "Museum", "sky_beat.wav")
    with wave.open(out, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((track * 32000).astype("<i2").tobytes())
    print("%s: %.1f s, %.1f MB" % (out, len(track) / RATE, os.path.getsize(out) / 1e6))


if __name__ == "__main__":
    main()
