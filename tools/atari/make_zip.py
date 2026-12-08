"""Zip a folder (its own name the top folder) with forward-slash entry names.

Windows PowerShell 5.1's Compress-Archive writes '\\' as the separator, which other systems' unzip tools keep in
the file names (a Linux user got 'Llamasoft on the Atari\\game\\...' files). Python's zipfile always writes '/'.

    python -P Tools/make_zip.py <folder> <out.zip>
    python -P Tools/make_zip.py --repack <in.zip> <out.zip>   (fix an existing zip's names, contents unchanged)
"""
import os
import sys
import zipfile


def make(folder, out):
    folder = os.path.abspath(folder)
    base = os.path.dirname(folder)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for root, dirs, files in os.walk(folder):
            dirs.sort()
            rel = os.path.relpath(root, base).replace(os.sep, "/")
            z.write(root, rel + "/")
            for f in sorted(files):
                z.write(os.path.join(root, f), rel + "/" + f)


def repack(src, out):
    with zipfile.ZipFile(src) as zin, zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zout:
        for info in zin.infolist():
            name = info.orig_filename.replace("\\", "/")
            new = zipfile.ZipInfo(name, info.date_time)
            new.compress_type = zipfile.ZIP_STORED if name.endswith("/") else zipfile.ZIP_DEFLATED
            new.external_attr = info.external_attr
            zout.writestr(new, zin.read(info))


def check(path):
    with zipfile.ZipFile(path) as z:
        bad = [i.orig_filename for i in z.infolist() if "\\" in i.orig_filename]
        if bad:
            sys.exit(f"{path}: {len(bad)} names with backslashes, e.g. {bad[0]}")
        if z.testzip() is not None:
            sys.exit(f"{path}: damaged entry {z.testzip()}")
        print(f"{path}: {len(z.infolist())} entries, all '/' separated")


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "--repack":
        repack(sys.argv[2], sys.argv[3])
        check(sys.argv[3])
    elif len(sys.argv) == 3:
        if os.path.exists(sys.argv[2]):
            os.remove(sys.argv[2])
        make(sys.argv[1], sys.argv[2])
        check(sys.argv[2])
    else:
        sys.exit(__doc__)
