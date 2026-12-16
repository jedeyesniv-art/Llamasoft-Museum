"""The museum's Tempest 3000 music: the 19 tracks out of the owner's own disc image (Tempest\\Tempest 3000.nuz), as
they are in it - one Ogg Vorbis stream per track (tools/tempest/t3k_compress.py made them from nuon.dat; the core
reads them: src/tempest/t3k_runtime/disc_image.cpp). Copied, not decoded: Godot plays Ogg Vorbis.

Out: Museum\\audio\\t3k\\track01.ogg ... (git-ignored, never shipped - T3K is not ours to give away; a release would
make them from the player's own disc the same way).

Usage: python -I tools/museum/t3k_music.py [nuz] [out folder]
"""
import os
import struct
import sys

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.normpath(os.path.join(here, "..", ".."))
nuz = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "Tempest", "Tempest 3000.nuz")
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(root, "Museum", "audio", "t3k")

with open(nuz, "rb") as f:
    head = f.read(32)
    if head[:8] != b"LLNUONZ1":
        sys.exit("not a .nuz: " + nuz)
    version, sectors, nseg = struct.unpack_from("<III", head, 8)
    if version != 1:
        sys.exit("unsupported .nuz version %d" % version)
    table = f.read(nseg * 32)
    os.makedirs(out, exist_ok=True)
    n = 0
    for i in range(nseg):
        first, count, kind, _pad, offset, size = struct.unpack_from("<IIIIQQ", table, i * 32)
        if kind != 1:
            continue   # (raw sectors: the program and its data)
        f.seek(offset)
        data = f.read(size)
        if data[:4] != b"OggS":
            sys.exit("segment %d is not an Ogg stream" % i)
        n += 1
        path = os.path.join(out, "track%02d.ogg" % n)
        with open(path, "wb") as o:
            o.write(data)
        print("%s  %.1f MB" % (path, size / 1048576.0))
print("%d tracks" % n)
