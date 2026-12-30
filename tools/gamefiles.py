r"""The collection's game files: every file a tile needs, and the bring-your-own folder (owner 2026-12-15: "one folder
of roms and bios, dump everything there, the launcher finds what it needs"; "a clean folder with all the bring your
own games and bios to zip to give to friends").

  python -I tools/gamefiles.py table            the table, from the files here -> res/gamefiles.tsv
  python -I tools/gamefiles.py byo OUT [--all]  the bring-your-own files (--all: every file) copied into OUT, in the
                                                layout below, with a README (the launcher sorts them by content anyway)
  python -I tools/gamefiles.py check DIR        what the launcher would find in DIR (a dump folder): known files and
                                                where they go, then what is still missing

res/gamefiles.tsv: kind, size, CRC-32, path - the path where the programs look for it, from the library's root (the
repo's root here; the release's own folder there): Vic\, C64\, ..., Atari\, Tempest\, Lightsynth\, Minotaur\. The
launcher (src/gamefiles.cpp) looks through the game files folder ("Game Files" beside it, or the setting game_files),
knows each file by its size and CRC-32 whatever it is called, and puts a hard link to it (a copy across drives) where
the table says. Kinds: ship (in the release: Llamasoft's own, public domain or given), byo (bring your own: sold now,
or someone else's), bios (bring your own firmware).
"""
import os
import shutil
import subprocess
import sys
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLE = os.path.join(ROOT, 'res', 'gamefiles.tsv')

# What is looked at, by folder (paths from the root, / separated). Each rule: a path prefix -> kind, or None (not a
# game file: notes, our own tools' output, development leftovers). The first rule that matches wins.
RULES = [
    # the 8-bit images: only the ones retro8's versions use (from retro8 --list, added below)
    ('Atari/d2k_art/', 'ship'),            # D2K's high-res art pack (made from the cartridge by tools/atari/d2k)
    ('Atari/docs/', 'ship'),               # Llamasoft's own notes on the disks
    ('Atari/Trip-A-Tron/', None),          # (Lightsynth\Trip-A-Tron is the one used)
    ('Atari/', 'ship'),                    # the ST / STE / TT / Falcon disks and the Defender 2000 cartridge
    ('Lightsynth/VirtualLightMachine.jag', 'bios'),   # the Jaguar CD's VLM (Atari's)
    ('Lightsynth/VLM2/vlm2.dat', 'ship'),  # VLM-2's own data alone, out of the RCA's firmware (tools/lightsynth/vlm2_data.py)
    ('Lightsynth/VLM2/nuon.zip', 'bios'),  # the Samsung DVD-N501's firmware update (its VLM-2 of 2000: an extra)
    ('Lightsynth/VLM2/', None),            # (development: the extracted firmware, notes)
    ('Lightsynth/Neon/', 'bios'),          # the Xbox 360 dashboard (Neon)
    ('Lightsynth/NeonCore/', 'bios'),      # Neon's part of it (the launcher takes it out of dash.xex)
    ('Lightsynth/seed/', None),            # (the programs' first settings: ours)
    ('Lightsynth/', 'ship'),               # Psychedelia, Colourspace (8-bit, ST), Trip-A-Tron, the manuals
    ('Minotaur/MinotaurRescueVR/d3d9.dll', None),   # (our helper: built)
    ('Minotaur/MinotaurRescueVR/mrvr_helper', None),   # (its settings / log)
    ('Minotaur/', 'ship'),                 # the nine IPAs, the bezels, Minotaur Rescue VR (CC BY-NC-ND)
    ('Tempest/TxK VR Demo/', 'ship'),      # TxK's PC beta (Frogacuda's gift)
    ('Tempest/vita_firmware/', 'bios'),    # Sony's
    ('Tempest/', 'byo'),                   # Tempest 2000, 3000, TxK (Vita), the VLM
    ('Music/Heart of Neon/', 'ship'),      # seven tracks of the film's music (Tony Longworth & d0kk, with their leave;
                                           # the album is sold: only these seven - SHIPPED_TRACKS below)
    ('Gridrunner/', 'ship'),               # (sgr.exe: the Amiga disk; the 8-bit ones as retro8's)
    ('deflex-windows.zip', 'ship'),
    ('hover-bovver-2-grand-theft-flymo-windows.zip', 'ship'),
]
SHIPPED_TRACKS = ('02', '10', '24', '30', '35', '38', '40')   # (Heart of Neon's, by their numbers)
SKIP_NAMES = {'Thumbs.db', 'desktop.ini', '.DS_Store'}


def eight_bit_files():
    """The files retro8's versions name (their first file found here), e.g. Vic/laserzone-vic20.zip."""
    exe = os.path.join(ROOT, 'build', 'retro8.exe')
    r = subprocess.run([exe, '--list'], capture_output=True, text=True, cwd=ROOT)
    out = set()
    for line in (r.stdout + r.stderr).splitlines():
        if '[' in line and line.rstrip().endswith(']'):
            for f in line[line.rindex('[') + 1:-1].split(','):
                f = f.strip().replace('\\', '/')
                if f and os.path.isfile(os.path.join(ROOT, f)):
                    out.add(f)
    return out


def kind_of(rel):
    for prefix, kind in RULES:
        if rel == prefix or rel.startswith(prefix):
            return kind
    return None


def crc_of(path):
    c = 0
    with open(path, 'rb') as f:
        while chunk := f.read(1 << 20):
            c = zlib.crc32(chunk, c)
    return c & 0xFFFFFFFF


def walk(top):
    for d, _, files in os.walk(os.path.join(ROOT, top)):
        for n in files:
            if n not in SKIP_NAMES:
                yield os.path.relpath(os.path.join(d, n), ROOT).replace('\\', '/')


def make_table():
    rows = {}
    for rel in eight_bit_files():
        rows[rel] = 'ship'   # (Llamasoft's 1996 readme: public domain; and Jeff's blessing)
    for top in ('Atari', 'Gridrunner', 'Lightsynth', 'Minotaur', 'Tempest', 'Music'):
        for rel in walk(top):
            k = kind_of(rel)
            if top == 'Music' and os.path.basename(rel)[:2] not in SHIPPED_TRACKS:
                raise SystemExit(f'{rel}: not one of the tracks we may ship - the rest of an album goes in Game Files\\Music')
            if k:
                rows[rel] = k
    for n in ('deflex-windows.zip', 'hover-bovver-2-grand-theft-flymo-windows.zip'):
        if os.path.isfile(os.path.join(ROOT, n)):
            rows[n] = 'ship'
    lines = ['# The collection\'s game files (tools/gamefiles.py table): kind, size, CRC-32, where it goes from the library\'s',
             '# root. The launcher knows a file in the game files folder by its size and CRC-32, whatever it is called.']
    count = {}
    for rel in sorted(rows, key=str.lower):
        p = os.path.join(ROOT, rel)
        lines.append(f'{rows[rel]}\t{os.path.getsize(p)}\t{crc_of(p):08x}\t{rel}')
        count[rows[rel]] = count.get(rows[rel], 0) + 1
    os.makedirs(os.path.dirname(TABLE), exist_ok=True)
    with open(TABLE, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    print(f'{TABLE}: {len(rows)} files ({", ".join(f"{k} {n}" for k, n in sorted(count.items()))})')


def read_table():
    rows = []
    for line in open(TABLE, encoding='utf-8'):
        if line.startswith('#') or not line.strip():
            continue
        kind, size, crc, rel = line.rstrip('\n').split('\t')
        rows.append((kind, int(size), int(crc, 16), rel))
    return rows


README = """GAME FILES FOR LLAMASOFT MUSEUM
(the ones the release can't include: games still sold, and other people's firmware)

Put everything in here - folders and all, or just the files - into the "Game Files" folder beside LlamasoftMuseum.exe
(or the folder chosen in the launcher's settings: Back > Game files > Choose the game files folder). The launcher knows each file
by its contents, whatever it is called or wherever it sits, and puts it where its game looks.

{lines}
"""


def make_byo(out, everything):
    rows = read_table()
    want = [r for r in rows if everything or r[0] in ('byo', 'bios')]
    missing, copied, size = [], 0, 0
    for kind, sz, crc, rel in want:
        src = os.path.join(ROOT, rel)
        if not os.path.isfile(src) or os.path.getsize(src) != sz or crc_of(src) != crc:
            missing.append(rel)
            continue
        dst = os.path.join(out, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(src, dst)
        copied += 1
        size += sz
    tops = {}
    for kind, sz, crc, rel in want:
        if rel not in missing:
            top = rel.split('/')[0] if rel.count('/') else rel
            tops.setdefault(top, set()).add(kind)
    lines = '\n'.join(f'  {t}\\  ({", ".join(sorted(k))})' for t, k in sorted(tops.items()))
    with open(os.path.join(out, 'README.txt'), 'w', encoding='utf-8', newline='\r\n') as f:
        f.write(README.format(lines=lines))
    print(f'{out}: {copied} files, {size / 1e6:.0f} MB')
    for m in missing:
        print('  not here (or changed):', m)


def check(folder):
    rows = read_table()
    by_key = {}
    for kind, sz, crc, rel in rows:
        by_key.setdefault((sz, crc), []).append(rel)
    sizes = {sz for _, sz, _, _ in rows}
    found = set()
    for d, _, files in os.walk(folder):
        for n in files:
            p = os.path.join(d, n)
            sz = os.path.getsize(p)
            if sz in sizes and (sz, crc_of(p)) in by_key:
                found.update(by_key[(sz, crc_of(p))])
    print(f'{folder}: {len(found)} of {len(rows)} known files')
    for kind, sz, crc, rel in rows:
        if rel not in found:
            print(f'  missing ({kind}): {rel}')


if __name__ == '__main__':
    a = sys.argv[1:]
    if a[:1] == ['table']:
        make_table()
    elif a[:1] == ['byo'] and len(a) >= 2:
        make_byo(a[1], '--all' in a)
    elif a[:1] == ['check'] and len(a) >= 2:
        check(a[1])
    else:
        print(__doc__)
