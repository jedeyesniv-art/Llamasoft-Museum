#!/usr/bin/env bash
# Fetches the third-party sources this repository builds with but does not carry, at the exact commits we use, and
# applies our patches (third_party/patches/<name>/*.patch). Run once after cloning, from Git Bash:
#   bash tools/get_third_party.sh
# Then: build.bat (the programs) and bash tools/build_cores.sh (the libretro cores).
#
# In the repository already: third_party/zlib (inflate only, from libretro-atari800's copy), third_party/resid
# (reSID from VICE 3.10, unmodified), third_party/patches, third_party/virtualjaguar (Virtual Jaguar, GPL-3, with
# Llamasoft on the Atari's patches: LLAMASOFT-NOTES.txt - d2k.exe), third_party/miniaudio (0.11.21, public domain),
# third_party/sse2neon (1.8.0, MIT, unmodified: VLM-2 on ARM).
# Fetched here (a folder that already exists is left alone):
#   third_party/SDL            SDL 3.4.16 (zlib licence), with third_party/patches/sdl (the Tempest fold)
#   third_party/vice-libretro  libretro/vice-libretro @ 9dba3735 (GPL-2) + our patches (VIC-20 sound overflow: a
#                              loaded state hung xvic; llama_vic20_cart_poke), branch llamasoft-vice - C64, VIC-20,
#                              C16 / Plus/4
#   third_party/atari800       libretro/libretro-atari800 @ 87ed799f (GPL-2), unmodified - Atari 8-bit (and AltirraOS
#                              for our atarilite)
#   third_party/fuse-libretro  libretro/fuse-libretro @ e997e2bc (GPL-3) + our patch (llama_fuse_peek), branch
#                              llamasoft-fuse - ZX Spectrum (dormant until a Spectrum version is added)
#   third_party/chips          floooh/chips @ 7ef8776f (zlib licence), unmodified - its Z80 (chips/z80.h) for our
#                              zxlite (src/native: the Spectrum games, native)
#   third_party/musashi        kstenerud/Musashi @ 313ebf1b (MIT-style), unmodified - the 68000 core of llamatron.exe
#                              (src/atari; our m68kconf.h is copied over its own at build time) and sgr.exe
#   third_party/libwebp        webmproject/libwebp @ 4fa21912 (v1.6.0, BSD 3-Clause), unmodified - its decoder, in the
#                              launcher (the games' documents: src/launcher_docs.cpp)
#   third_party/grpp           Frogacuda/Gridrunner-Enhanced-Edition @ 5e7a8f98 (release 1.2.0; its code 0BSD, the
#                              Llamasoft material and assets reserved - see its LICENSE.txt) + our patches (--edition,
#                              --default-fullscreen, --quit-on-close, desktop GL on Proton), branch llamasoft-grpp -
#                              Gridrunner++ (tools/gridrunner/build_grpp.bat; the Gridrunner Collection's)
#   third_party/openminotaur   Frogacuda/OpenMinotaur @ f2c72242 (release 1.0.1; its code 0BSD, the games' material
#                              Llamasoft's - see its LICENSE.txt) + our patch (--one-game, --volume), branch
#                              llamasoft-openminotaur - the Android app's second way to play the nine iOS games
#   third_party/gl4es          ptitSeb/gl4es @ afa2a346 (MIT) + our patch: touchHLE's drawing in the Android app
#   third_party/touchhle       touchHLE/touchHLE @ ca1de89c (MPL-2.0) + the Minotaur Project's commits and ours (branch
#                              llamasoft-touchhle; never offered upstream: touchHLE takes no AI-written code) and its
#                              vendor submodules (SDL 2, dynarmic, openal-soft, stb) and Boost 1.81.0 (headers, for dynarmic) - the iOS games, minotaur.exe
#                              (tools/minotaur/build_touchhle.bat)
#   reference/<game>           mwenge's disassemblies (references only - no licence stated; their orig/ folders hold
#                              the original game files: never in our git). Laser Zone and Andes Attack have none.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TP="$ROOT/third_party"

fetch_at() {   # <dir> <url> <sha> [<branch> <patch dir>]
  local dir="$1" url="$2" sha="$3" branch="${4:-}" patches="${5:-}"
  if [ -e "$dir" ]; then echo "exists, left alone: $dir"; return; fi
  echo "== $dir <- $url @ ${sha:0:8}"
  git init -q "$dir"
  git -C "$dir" remote add origin "$url"
  git -C "$dir" fetch -q --depth 1 origin "$sha"
  git -C "$dir" checkout -q -b "${branch:-pinned}" FETCH_HEAD
  if [ -n "$patches" ]; then
    git -C "$dir" -c user.name=build -c user.email=build@localhost am -q --committer-date-is-author-date "$patches"/*.patch
    echo "   applied $(ls "$patches"/*.patch | wc -l) patch(es)"
  fi
}

if [ -e "$TP/SDL" ]; then echo "exists, left alone: $TP/SDL"
else git clone -q --depth 1 --branch release-3.4.16 https://github.com/libsdl-org/SDL "$TP/SDL"
  # the Tempest Collection's patch (folded in 2026-12-14): the GPU renderer's vertex uploads append within one buffer
  # per command buffer - no mid-picture stalls the first time a big effect shows (native Tempest 2000)
  for p in "$TP/patches/sdl/"*.patch; do (cd "$TP/SDL" && patch -p1 -s < "$p"); done
fi
fetch_at "$TP/vice-libretro" https://github.com/libretro/vice-libretro 9dba3735d988a857a596cabcc0281ad20bcc90e4 \
  llamasoft-vice "$TP/patches/vice-libretro"
fetch_at "$TP/atari800" https://github.com/libretro/libretro-atari800 87ed799f7c7f4366f4253169a1cddc7efb9ab80d
fetch_at "$TP/fuse-libretro" https://github.com/libretro/fuse-libretro e997e2bc32c888348f862f69f2c53babfedf7791 \
  llamasoft-fuse "$TP/patches/fuse-libretro"

fetch_at "$TP/musashi" https://github.com/kstenerud/Musashi 313ebf1bd9f4d0d93341eb5ce21fd8a119e9dbdd
fetch_at "$TP/libwebp" https://github.com/webmproject/libwebp 4fa21912338357f89e4fd51cf2368325b59e9bd9   # v1.6.0
fetch_at "$TP/chips" https://github.com/floooh/chips 7ef8776f637a6424ac615da64de6b968b06de791
fetch_at "$TP/grpp" https://github.com/Frogacuda/Gridrunner-Enhanced-Edition 5e7a8f985f40e3d7e49d42523eeb9a67818e49b3 \
  llamasoft-grpp "$TP/patches/grpp"
# (the Android app's iOS games)
fetch_at "$TP/openminotaur" https://github.com/Frogacuda/OpenMinotaur f2c72242ff8ffe56e68157fd3825913ef798f863 \
  llamasoft-openminotaur "$TP/patches/openminotaur"

# (Android: OpenGL 2.1 on OpenGL ES 2.0, for our touchHLE)
fetch_at "$TP/gl4es" https://github.com/ptitSeb/gl4es afa2a3466a91b6e84c284e95e7586107c4cbd869 \
  llamasoft-gl4es "$TP/patches/gl4es"

if [ -e "$TP/touchhle" ]; then echo "exists, left alone: $TP/touchhle"
else
  fetch_at "$TP/touchhle" https://github.com/touchHLE/touchHLE ca1de89c578e79746f33c1332e28efd106c334ba \
    llamasoft-touchhle "$TP/patches/touchhle"
  git -C "$TP/touchhle" submodule update -q --init --recursive
fi
if [ ! -e "$TP/touchhle/vendor/boost/boost/version.hpp" ]; then   # (dynarmic's; upstream's dev-docs/building.md)
  echo "== $TP/touchhle/vendor/boost <- Boost 1.81.0 (Boost Software License)"
  tmp="$(mktemp -d)"
  curl -sSL -o "$tmp/boost.tar.gz" https://archives.boost.io/release/1.81.0/source/boost_1_81_0.tar.gz
  tar -xzf "$tmp/boost.tar.gz" -C "$tmp"
  mv "$tmp/boost_1_81_0" "$TP/touchhle/vendor/boost"
  rm -rf "$tmp"
fi

# Godot 4.8 (the museum spike, src/museum): the official Windows build, checked against the release's SHA-512 list
if [ ! -f "$TP/godot/Godot_v4.8-stable_win64.exe" ]; then
  mkdir -p "$TP/godot"
  GD=https://github.com/godotengine/godot/releases/download/4.8-stable
  curl -sSL -o "$TP/godot/godot.zip" "$GD/Godot_v4.8-stable_win64.exe.zip"
  curl -sSL -o "$TP/godot/SHA512-SUMS.txt" "$GD/SHA512-SUMS.txt"
  want="$(grep 'Godot_v4.8-stable_win64.exe.zip' "$TP/godot/SHA512-SUMS.txt" | cut -d' ' -f1)"
  have="$(sha512sum "$TP/godot/godot.zip" | cut -d' ' -f1)"
  if [ -n "$want" ] && [ "$want" = "$have" ]; then (cd "$TP/godot" && unzip -o -q godot.zip); else echo "godot: checksum mismatch"; fi
  rm -f "$TP/godot/godot.zip"
fi

# Godot 4.8's export templates (the museum's release build: tools/museum/export.ps1), Windows only kept, checked against
# the same SHA-512 list (the download is 1.35 GB: every platform)
if [ ! -f "$TP/godot/templates/windows_release_x86_64.exe" ]; then
  mkdir -p "$TP/godot/templates"
  GD=https://github.com/godotengine/godot/releases/download/4.8-stable
  curl -sSL -o "$TP/godot/templates.tpz" "$GD/Godot_v4.8-stable_export_templates.tpz"
  want="$(grep ' Godot_v4.8-stable_export_templates.tpz' "$TP/godot/SHA512-SUMS.txt" | cut -d' ' -f1)"
  have="$(sha512sum "$TP/godot/templates.tpz" | cut -d' ' -f1)"
  if [ -n "$want" ] && [ "$want" = "$have" ]; then
    (cd "$TP/godot" && unzip -o -q -j templates.tpz 'templates/version.txt' 'templates/windows_*_x86_64*.exe' -d templates)
  else echo "godot templates: checksum mismatch"; fi
  rm -f "$TP/godot/templates.tpz"
fi

# mwenge's disassemblies of the games here (and of ones we may add)
REF="$ROOT/reference"
fetch_at "$REF/ancipital"                https://github.com/mwenge/ancipital                a357791f483df460425be7996dd0adc3bd5ef442
fetch_at "$REF/attackofthemutantcamels"  https://github.com/mwenge/attackofthemutantcamels  8265d3cf0058a65d0cc8421622985344af3324c3
fetch_at "$REF/batalyx"                  https://github.com/mwenge/batalyx                  58a2bb594f107861afe0fec2d042fdff5d28c8b8
fetch_at "$REF/hellgate"                 https://github.com/mwenge/hellgate                 e7d0e8c82875df22262e1b2980d147b953c5164b
fetch_at "$REF/hoverbovver"              https://github.com/mwenge/hoverbovver              3f3f9558d8a891fcb4d6a61dd764e2917607d645
fetch_at "$REF/iridisalpha"              https://github.com/mwenge/iridisalpha              2d52a71bafe019c460ade3a76e5f292c26ffa518
fetch_at "$REF/iatheory"                 https://github.com/mwenge/iatheory                 3a47fb33f16510d69d6fe4d4962080fd100d3cdd
fetch_at "$REF/mamallama"                https://github.com/mwenge/mamallama                8a384ee254e053506ae192060168a14bb6ffed51
fetch_at "$REF/revengeofthemutantcamels" https://github.com/mwenge/revengeofthemutantcamels aa8a1612eaa08a70a32b1355d33f2170490a189a
fetch_at "$REF/sheepinspace"             https://github.com/mwenge/sheepinspace             46aa991dec5f540e09508fa8b2d2008b56dec941
fetch_at "$REF/metallama"                https://github.com/mwenge/metallama                419ebab845a35493fd9e488546ea09a2baabe64f
fetch_at "$REF/returnofthemutantcamels"  https://github.com/mwenge/returnofthemutantcamels  e423866116ff9b3895116b6c2c9a070ab73f16fa
fetch_at "$REF/gridrunner"               https://github.com/mwenge/gridrunner               4f6cb5db0dae1aebd6b161f0d1db8b96e27f1581
fetch_at "$REF/matrix"                   https://github.com/mwenge/matrix                   92812ea21800e45a710c4f6842abc42a5259c57f
fetch_at "$REF/voidrunner"               https://github.com/mwenge/voidrunner               6c0ba28c34a7f2747bdcd416ecd5ed49205b5baa
echo "done"
