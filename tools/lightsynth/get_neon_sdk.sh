#!/usr/bin/env bash
# Neon's ReXGlue SDK (the Lightsynth fold; src/lightsynth/neon): fetched, patched and built here, never in git.
#   bash tools/lightsynth/get_neon_sdk.sh
# ReXGlue (github.com/rexglue/rexglue-sdk, BSD-3-Clause) at the nightly commit bd833a2a, with the Galaga Legions DX
# port's patches 0001-0010 and Neon's 0011 (all in src/lightsynth/neon/patches/rexglue-sdk; its README says what each
# does). Source -> src/lightsynth/neon/third_party/rexglue-sdk-src, installed -> .../rexglue-sdk/win-amd64 (what
# Neon's build takes as CMAKE_PREFIX_PATH: rexglue.exe for the code generation, the headers, the runtime libraries).
# Also stb_image.h (from the SDK's own thirdparty/stb, unmodified) -> .../third_party/stb.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
NEON="$ROOT/src/lightsynth/neon"
SRC="$NEON/third_party/rexglue-sdk-src"
COMMIT=bd833a2ab69d305f99ddf57418fc38ffec8af93d
mkdir -p "$NEON/third_party"
if [ ! -d "$SRC/.git" ]; then
  git clone https://github.com/rexglue/rexglue-sdk.git "$SRC"
fi
cd "$SRC"
if ! git log --format=%s | grep -q "Memory: function table in the heap that holds the image"; then
  git checkout -f "$COMMIT"
  git submodule update --init --recursive
  # Git on Windows checks out libmspack's symlinks as small text files naming their targets: a copy of each instead
  for f in thirdparty/libmspack/cabextract/mspack/*; do
    if [ -f "$f" ] && [ "$(wc -c < "$f")" -lt 200 ] && ! grep -q '[{};]' "$f"; then
      target="$(dirname "$f")/$(cat "$f")"
      [ -f "$target" ] && cp --remove-destination "$target" "$f"
    fi
  done
  # (the patches as commits: a local identity, nobody's address)
  GIT_COMMITTER_NAME=build GIT_COMMITTER_EMAIL=build@localhost git -c core.autocrlf=false am --keep-cr \
    "$NEON"/patches/rexglue-sdk/00*.patch
fi
cmd //c "$(cygpath -w "$ROOT/tools/lightsynth/build_neon_sdk.bat")"
mkdir -p "$NEON/third_party/stb"
cp "$SRC/thirdparty/stb/stb_image.h" "$NEON/third_party/stb/"
echo "Neon's SDK: $NEON/third_party/rexglue-sdk/win-amd64"
