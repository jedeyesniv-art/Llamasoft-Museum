"""The licences folder of a play folder / release: every part we ship, who made it, its licence, where its source is.

    python -I tools/licences.py OUT [--edition=collection|museum|android|android-museum] [--release]

Writes OUT\\THIRD-PARTY-NOTICES.txt (the list: PARTS below), OUT\\SOURCE.txt, our own LICENSE and OUT\\texts\\ (each
licence whole). The texts come from the parts' own copies in third_party\\, or licences\\texts\\ here where a part
brings none (Godot's: Engine.get_license_text / get_copyright_info / get_license_info of the version we export with;
Vita3K's: its repository at our commit); touchHLE's from the program itself (--copyright: it lists its 60-odd Rust
crates). licences\\models.tsv: the museum's downloaded models, as their files name themselves. A text missing = it fails.

A NEW PART: a row in PARTS (and res\\credits.txt). --release fails until SOURCE_URL is set: the GPL programs' source has
to be somewhere a player can get it.
"""
import os, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE_URL = "https://github.com/jedeyesniv-art/Llamasoft-Museum"   # the public repository

T = "third_party/"
# part, whose, licence, where it is in the folder, its source, its text(s) here, "museum" = the editions with the museum only, "android" the app's, "pc-museum" / "android-museum" the one
PARTS = [
    ("SDL 3.4.16", "Sam Lantinga and contributors", "zlib", "every program of ours", "https://libsdl.org",
     [("SDL 3 - zlib.txt", T + "SDL/LICENSE.txt")], ""),
    ("VICE (libretro/vice-libretro 9dba3735), with our patches", "the VICE team; the libretro port's authors", "GPL 2 or later",
     "cores\\vice_*.dll, lightsynth\\vice_x64_libretro.dll", "https://github.com/libretro/vice-libretro",
     [("VICE - GPL-2.0.txt", T + "vice-libretro/COPYING")], ""),
    ("reSID (from VICE 3.10)", "Dag Lem", "GPL 2 or later", "retro8.exe", "https://sourceforge.net/projects/vice-emu/",
     [("reSID - GPL-2.0.txt", T + "resid/COPYING")], ""),
    ("The Commodore 64, VIC-20 and Plus/4 system ROMs", "Commodore; as VICE distributes them", "(c) their owner",
     "roms\\c64, roms\\vic20, roms\\c16", "", [], ""),
    ("Atari800 (libretro/libretro-atari800 87ed799f)", "the Atari800 development team", "GPL 2 or later",
     "cores\\atari800_libretro.dll, lightsynth\\atari800_libretro.dll", "https://github.com/libretro/libretro-atari800",
     [("Atari800 - GPL-2.0.txt", T + "atari800/atari800/COPYING")], ""),
    ("AltirraOS", "Avery Lee", "all-permissive", "retro8.exe, the Atari800 cores", "https://www.virtualdub.org/altirra.html",
     [("AltirraOS - all-permissive.txt", "licences/texts/AltirraOS - all-permissive.txt")], ""),
    ("Fuse (libretro/fuse-libretro e997e2bc) with libspectrum, with our patch", "Philip Kendall and the Fuse team", "GPL 3",
     "cores\\fuse_libretro.dll", "https://github.com/libretro/fuse-libretro",
     [("Fuse - GPL-3.0.txt", T + "fuse-libretro/LICENSE"), ("Fuse - bzip2.txt", T + "fuse-libretro/bzip2/LICENSE")], ""),
    ("The ZX Spectrum's 48K ROM", "Amstrad, who allow its distribution with emulators and keep the copyright", "(c) Amstrad",
     "roms\\zx, cores\\fuse_libretro.dll", "",
     [("ZX Spectrum ROM - Amstrad's permission.txt", T + "fuse-libretro/fuse/roms/README.copyright")], ""),
    ("The Z80 of floooh's chips (7ef8776f)", "Andre Weissflog", "zlib", "retro8.exe", "https://github.com/floooh/chips",
     [("chips - zlib.txt", T + "chips/LICENSE")], ""),
    ("Musashi (313ebf1b)", "Karl Stenerud", "MIT-style", "llamatron.exe, sgr.exe, lightsynth\\Trip-A-Tron\\tripatron.exe",
     "https://github.com/kstenerud/Musashi", [("Musashi - MIT-style.txt", "licences/texts/Musashi - MIT-style.txt")], ""),
    ("SoftFloat 2b (part of Musashi)", "John R. Hauser", "its own notice", "the same programs as Musashi",
     "http://www.jhauser.us/arithmetic/SoftFloat.html", [("SoftFloat 2b - its notice.txt", "licences/texts/SoftFloat 2b - its notice.txt")], ""),
    ("The YM2149 volume levels of ayumi", "Peter Sovietov", "MIT", "llamatron.exe, sgr.exe, lightsynth\\Trip-A-Tron\\tripatron.exe",
     "https://github.com/true-grue/ayumi", [("ayumi - MIT.txt", "licences/texts/ayumi - MIT.txt")], ""),
    ("Virtual Jaguar (libretro/virtualjaguar-libretro), with our changes", "David Raingeard, James Hammons and contributors",
     "GPL 3", "d2k.exe, tempest\\t2k.exe", "https://github.com/libretro/virtualjaguar-libretro",
     [("Virtual Jaguar - GPL-3.0.txt", T + "virtualjaguar/LICENSE"),
      ("libchdr (in Virtual Jaguar) - BSD-3-Clause.txt", T + "virtualjaguar/deps/libchdr/LICENSE.txt"),
      ("LZMA SDK (in libchdr) - public domain.txt", T + "virtualjaguar/deps/libchdr/deps/lzma-25.01/LICENSE")], ""),
    ("Vita3K (WizzardSK/vita3k-libretro 29ad0e79), with our patches", "the Vita3K team; the libretro port's author", "GPL 2 or later",
     "tempest\\vita3k_libretro.dll", "https://github.com/WizzardSK/vita3k-libretro",
     [("Vita3K - GPL-2.0.txt", "licences/texts/Vita3K - GPL-2.0.txt")], ""),
    ("touchHLE (ca1de89c), with our patches", "hikari_no_yume and the touchHLE project's contributors",
     "MPL 2.0 (its source); GPL 3 or later (the program as built)",
     "touchhle\\ (its fonts' and libraries' licences are in touchHLE_fonts\\ and touchHLE_dylibs\\)", "https://touchhle.org",
     [("touchHLE - MPL-2.0.txt", T + "touchhle/LICENSE"), ("touchHLE - the program's own notices.txt", "touchHLE --copyright"),
      ("OpenAL Soft (in touchHLE) - LGPL-2.0.txt", T + "touchhle/vendor/openal-soft/COPYING")], ""),
    ("Gridrunner++ Enhanced Edition 1.3.0, with our patches", "Frogacuda", "0BSD (its code); the game's material is Llamasoft's",
     "grpp\\ (its own licence files are there)", "https://github.com/Frogacuda/Gridrunner-Enhanced-Edition",
     [("Gridrunner++ Enhanced Edition - LICENSE.txt", T + "grpp/LICENSE.txt")], ""),
    ("gl4es (afa2a346), with our patch (the Android app)", "Sebastien Chevalier, Ryan Hileman and the gl4es contributors", "MIT",
     "libtouchhle.so", "https://github.com/ptitSeb/gl4es", [("gl4es - MIT.txt", T + "gl4es/LICENSE")], "android"),
    ("SDL 2 (the Android app: in touchHLE)", "Sam Lantinga and the SDL contributors", "zlib", "libSDL2.so", "https://libsdl.org",
     [("SDL 2 - zlib.txt", T + "touchhle/vendor/SDL/LICENSE.txt")], "android"),
    ("sse2neon 1.8.0 (the Android app)", "the sse2neon contributors", "MIT", "libvlm2.so", "https://github.com/DLTcollab/sse2neon",
     [("sse2neon - MIT.txt", T + "sse2neon/LICENSE")], "android"),
    ("Tempest 2000 native and Tempest 3000 native", "Frogacuda, with this project's changes", "see its attribution",
     "tempest\\t2k_native.exe, tempest\\t3k.exe", "https://github.com/Frogacuda",
     [("Tempest 3000 native - attribution.txt", "licences/texts/Tempest 3000 native - attribution.txt")], ""),
    ("Neon", "this project; built with the ReXGlue SDK, SIMDe, {fmt}, stb and miniaudio", "MIT-0; theirs",
     "lightsynth\\Neon\\ (its own licenses\\ folder has each)", "https://github.com/rexglue/rexglue-sdk",
     [("Neon - its third-party notices.txt", "src/lightsynth/neon/licenses/THIRD-PARTY-NOTICES.txt")], ""),
    ("VLM2-Nuon: the feed of the native VLM-2", "MoparStephen", "MIT", "lightsynth\\vlm2.exe",
     "https://github.com/MoparStephen/VLM2-Nuon", [("VLM2-Nuon - MIT.txt", "licences/texts/VLM2-Nuon - MIT.txt")], ""),
    ("libsndfile", "Erik de Castro Lopo and contributors", "LGPL 2.1 or later", "tempest\\libsndfile_x64.dll (a DLL of its own: it can be replaced)",
     "https://github.com/libsndfile/libsndfile", [("libsndfile - LGPL-2.1.txt", T + "tempest/libsndfile/COPYING")], ""),
    ("miniaudio 0.11.21", "David Reid", "public domain or MIT-0", "llamatron.exe, lightsynth\\, musicbox.exe, filmbox.exe",
     "https://github.com/mackron/miniaudio", [("miniaudio - public domain or MIT-0.txt", T + "miniaudio/LICENSE")], ""),
    ("miniz", "Rich Geldreich, RAD Game Tools, Valve Software", "MIT", "lightsynth\\, tempest\\", "https://github.com/richgel999/miniz",
     [("miniz - MIT.txt", T + "tempest/miniz/LICENSE")], ""),
    ("zlib (its inflate)", "Jean-loup Gailly and Mark Adler", "zlib", "LlamasoftMuseum.exe, retro8.exe, sgr.exe", "https://zlib.net",
     [("zlib - zlib licence.txt", "licences/texts/zlib - zlib licence.txt")], ""),
    ("stb_vorbis, stb_image, stb_truetype", "Sean Barrett and contributors", "public domain or MIT",
     "LlamasoftMuseum.exe, retro8.exe, tempest\\t3k.exe, lightsynth\\, musicbox.exe, filmbox.exe", "https://github.com/nothings/stb",
     [("stb - public domain or MIT.txt", T + "touchhle/vendor/stb/LICENSE")], ""),
    ("libwebp (its decoder)", "Google", "BSD 3-Clause", "LlamasoftMuseum.exe", "https://github.com/webmproject/libwebp",
     [("libwebp - BSD-3-Clause.txt", T + "libwebp/COPYING"), ("libwebp - patents.txt", T + "libwebp/PATENTS")], ""),
    ("QR Code generator", "Project Nayuki", "MIT", "LlamasoftMuseum.exe", "https://www.nayuki.io/page/qr-code-generator-library",
     [("QR Code generator - MIT.txt", "licences/texts/QR Code generator - MIT.txt")], ""),
    ("The libretro API", "the RetroArch team", "MIT", "retro8.exe, lightsynth\\, tempest\\, d2k.exe", "https://www.libretro.com",
     [("libretro API - MIT.txt", "licences/texts/libretro API - MIT.txt")], ""),
    ("ibxm (as libretro-common's module player, rmodtracker)", "Martin Cameron; the RetroArch team", "BSD 3-Clause",
     "lightsynth\\, musicbox.exe", "https://github.com/martincameron/micromod", [("ibxm - BSD-3-Clause.txt", "licences/texts/ibxm - BSD-3-Clause.txt")], ""),
    ("Inter", "Rasmus Andersson and the Inter project's authors", "SIL Open Font License 1.1", "the launcher's and the museum's text",
     "https://github.com/rsms/inter", [("Inter - OFL-1.1.txt", "licences/texts/Inter - SIL Open Font License 1.1.txt")], ""),
    ("Minotaur Rescue VR", "Llamasoft", "CC BY-NC-ND 3.0", "library\\Minotaur\\MinotaurRescueVR (as it came, its License.rtf with it)", "", [], ""),
    ("Seven tracks of Heart of Neon's soundtrack", "Tony Longworth and d0kk (Paul Docherty)", "used with permission",
     "library\\Music\\Heart of Neon", "https://tonylongworth.bandcamp.com/album/heart-of-neon-original-film-soundtrack", [], ""),
    ("Microsoft's Visual C++ runtime and Direct3D shader compiler", "Microsoft", "redistributable",
     "vcruntime140*.dll, msvcp140*.dll, concrt140.dll, tempest\\t2k_d3dcompiler.dll", "", [], ""),
    ("Godot Engine 4.8", "Juan Linietsky, Ariel Manzur and the Godot contributors", "MIT", "museum\\museum.exe; in the Android app libgodot_android.so, with our patch", "https://godotengine.org",
     [("Godot Engine 4.8 - MIT, and its parts.txt", "licences/texts/Godot Engine 4.8 - MIT, and its own third-party parts.txt")], "museum"),
    ("AndroidX, Kotlin's library and its coroutines (the Android app: Godot asks for them)", "the Android Open Source Project; JetBrains", "Apache 2.0",
     "the app's own code", "https://developer.android.com/jetpack/androidx, https://github.com/JetBrains/kotlin",
     [("Apache-2.0.txt", "licences/texts/Apache-2.0.txt")], "android-museum"),
    ("FFmpeg 8.1.4 (b591b1fc), its decoders alone, not changed", "the FFmpeg developers", "LGPL 2.1 or later",
     "filmbox.exe (linked in: our source has all it takes to build it with another FFmpeg - tools/museum/build_ffmpeg.sh, src/filmbox)",
     "https://github.com/FFmpeg/FFmpeg", [("FFmpeg - LGPL-2.1.txt", T + "ffmpeg/COPYING.LGPLv2.1")], "pc-museum"),
    ("Heart of Neon's trailer", "Paul Docherty; music by Tony Longworth and d0kk (Paul Docherty)", "used with permission", "museum\\files\\films",
     "https://www.heartofneon.com", [], "pc-museum"),
    ("OpenVR's interface", "Valve Corporation", "BSD 3-Clause", "vrexhibit\\", "https://github.com/ValveSoftware/openvr",
     [("OpenVR - BSD-3-Clause.txt", T + "openvr/LICENSE")], "pc-museum"),
    ("Surfaces, decals and props", "ambientCG; Poly Haven", "CC0", "museum\\files\\", "https://ambientcg.com, https://polyhaven.com", [], "museum"),
    ("VSCO 2 Community Edition's upright piano (the music over the lawn)", "Versilian Studios; Simon Dalzell of Ivy Audio", "CC0",
     "museum\\files\\audio\\lawn", "https://github.com/sgossner/VSCO-2-CE", [], "museum"),
    ("Rainforest atmosphere, Tambopata (the second room's air)", "Thijs Geritz", "public domain", "museum\\files\\audio\\room2",
     "https://archive.org/details/aporee_40905_46690", [], "museum"),
]
GAMES = """The games are (c) Jeff Minter / Llamasoft and their publishers; where each one came from is in the launcher's credits
(Back > Credits; credits.txt). The names and marks of the machines and their makers are their owners', shown to tell
their history. The games' documents - manuals, inlays, newsletters, magazine pages and covers, book covers - are
(c) their writers and publishers, kept here as part of the games' record; each one's source is in the credits too.
This is an unofficial archive, not a Llamasoft or Atari product."""


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(args) != 1: sys.exit(__doc__)
    edition = next((a[10:] for a in sys.argv if a.startswith("--edition=")), "collection")
    museum, release = edition.endswith("museum"), "--release" in sys.argv
    out, texts = args[0], os.path.join(args[0], "texts")
    if release and not SOURCE_URL: sys.exit("licences: SOURCE_URL is not set (tools/licences.py): a release has to say where its source is")
    os.makedirs(texts, exist_ok=True)
    lines, missing = [], []
    editions = {"museum": ("", "museum", "pc-museum"), "android": ("", "android"), "android-museum": ("", "android", "museum", "android-museum")}.get(edition, ("",))
    parts = [p for p in PARTS if p[6] in editions]
    for i, (name, who, lic, where, src, files, _) in enumerate(parts, 1):
        lines += ["%d. %s" % (i, name), "    By:       " + who, "    Licence:  " + lic, "    Where:    " + where]
        if src: lines.append("    From:     " + src)
        for title, path in files:
            lines.append("    Text:     texts\\" + title)
            to = os.path.join(texts, title)
            if path == "touchHLE --copyright":
                exe = os.path.join(ROOT, "build", "touchhle", "touchHLE.exe")
                with tempfile.TemporaryDirectory() as d:   # (it leaves a log where it runs)
                    r = subprocess.run([exe, "--copyright"], capture_output=True, timeout=30, cwd=d) if os.path.exists(exe) else None
                said = (r.stdout + r.stderr).decode("utf-8", "replace").replace("\r\n", "\n") if r else ""
                at = said.find("The following authorship")
                if at < 0: missing.append(title); continue
                open(to, "w", encoding="utf-8", newline="\r\n").write(said[at:])
            elif os.path.exists(os.path.join(ROOT, path)):
                shutil.copyfile(os.path.join(ROOT, path), to)
            else: missing.append(path)
        lines.append("")
    if missing: sys.exit("licences: missing texts:\n  " + "\n  ".join(missing))
    if museum:
        lines += ["THE MUSEUM'S 3D MODELS", "----------------------",
                  "From Sketchfab, each under Creative Commons Attribution 4.0 (texts\\Creative Commons Attribution 4.0.txt;",
                  "https://creativecommons.org/licenses/by/4.0/). All were changed: scaled and set down, their pictures made smaller,",
                  "some cut, repainted or remodelled (credits.txt says which).", ""]
        for row in open(os.path.join(ROOT, "licences", "models.tsv"), encoding="utf-8"):
            if row.startswith("#"): continue
            title, author, lic, link = row.rstrip("\n").split("\t")
            assert lic == "CC-BY-4.0", row
            lines += ["  \"%s\" by %s" % (title, author), "      " + link]
        lines.append("")
        shutil.copyfile(os.path.join(ROOT, "licences", "texts", "Creative Commons Attribution 4.0.txt"),
                        os.path.join(texts, "Creative Commons Attribution 4.0.txt"))
    source = SOURCE_URL or "(its address is added when the project is published)"
    head = ["LLAMASOFT MUSEUM - THIRD-PARTY NOTICES", "======================================", "",
            "Our own code is MIT No Attribution (Llamasoft Museum - LICENSE.txt). The programs also use, or come with, the",
            "parts below, each under its own licence; paths are from the Collection folder. A program that has GPL code in it",
            "is distributed as a whole under that GPL: retro8.exe (GPL 2 or later), d2k.exe, tempest\\t2k.exe and",
            "touchhle\\touchHLE.exe (GPL 3). Where the source of all of it is: SOURCE.txt.", "", GAMES, "", "THE PARTS", "---------", ""]
    write = lambda n, ls: open(os.path.join(out, n), "w", encoding="utf-8", newline="\r\n").write("\n".join(ls) + "\n")
    write("THIRD-PARTY-NOTICES.txt", head + lines)
    write("SOURCE.txt", ["WHERE THE SOURCE IS", "===================", "",
          "The source of Llamasoft Museum, at the version you have, with every change we made to other people's programs",
          "(third_party\\patches) and the scripts that fetch each one at the exact version we build (tools\\get_third_party.sh,",
          "tools\\tempest\\get_vita3k.sh) and build it (build.bat, tools\\build_cores.sh):", "", "    " + source, "",
          "The projects themselves: the addresses in THIRD-PARTY-NOTICES.txt."])
    shutil.copyfile(os.path.join(ROOT, "LICENSE"), os.path.join(out, "Llamasoft Museum - LICENSE.txt"))
    print("licences: %d parts, %d texts -> %s" % (len(parts), len(os.listdir(texts)), out))
    if not SOURCE_URL: print("licences: SOURCE.txt has no address yet (SOURCE_URL: set it before a release)")


main()
