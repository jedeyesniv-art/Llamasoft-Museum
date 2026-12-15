"""Psychedelia (1984, C64) off its disk, for retro8's native row psychedelia_c64_native (the museum's far wall).

    python -I tools/psychedelia_extract.py   -> C64\\psychedelia-c64.prg (not in git)

The disk (Lightsynth\\Psychedelia (1984)(Llamasoft).d64, the Lightsynth Collection's) holds one program,
PSYCHEDE.PRG: its sectors are followed from the directory (track 18) and written out as they are.
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def offset(track, sector):
    n = 0
    for t in range(1, track):
        n += 21 if t <= 17 else 19 if t <= 24 else 18 if t <= 30 else 17
    return (n + sector) * 256


def main():
    disk = open(os.path.join(ROOT, "Lightsynth", "Psychedelia (1984)(Llamasoft).d64"), "rb").read()
    track, sector = 18, 1
    first = None
    while track and first is None:
        block = disk[offset(track, sector):offset(track, sector) + 256]
        for i in range(8):
            entry = block[i * 32:(i + 1) * 32]
            if entry[2] & 7 == 2:          # a PRG
                first = (entry[3], entry[4])
                break
        track, sector = block[0], block[1]
    if first is None:
        sys.exit("no program on the disk")
    out = bytearray()
    track, sector = first
    while track:
        block = disk[offset(track, sector):offset(track, sector) + 256]
        track, sector = block[0], block[1]
        out += block[2:256] if track else block[2:sector + 1]
    path = os.path.join(ROOT, "C64", "psychedelia-c64.prg")
    open(path, "wb").write(out)
    print(path, len(out), "bytes, loads at $%04X" % (out[0] | out[1] << 8))


if __name__ == "__main__":
    main()
