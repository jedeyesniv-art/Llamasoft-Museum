#!/usr/bin/env bash
# The libretro cores for Android (tools/build_cores.sh's list), with the NDK's ndk-build and each core's own jni/
# files -> build-android/jniLibs/<abi>/lib<core>_libretro.so. Nothing is written into third_party.
#   bash tools/android/build_cores.sh [x64sc xvic xplus4 x64 atari800]      ABIS="arm64-v8a x86_64" by default
# (fuse has no jni/: the Spectrum games are native ones there.)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd -W 2>/dev/null || pwd)"
SDK="${ANDROID_HOME:-C:/Android/sdk}"
NDK="$SDK/ndk/27.2.12479018"
ABIS="${ABIS:-arm64-v8a x86_64}"
targets=("$@"); [ ${#targets[@]} -eq 0 ] && targets=(x64sc xvic xplus4 x64 atari800)
fail=0
for t in "${targets[@]}"; do
  if [ "$t" = atari800 ]; then src="$ROOT/third_party/atari800"; name=atari800_libretro
  else src="$ROOT/third_party/vice-libretro"; name="vice_${t}_libretro"; fi
  out="$ROOT/build-android/cores/$t"; mkdir -p "$out" "$ROOT/logs/android"
  find "$out" -name linker.list -delete   # (APP_SHORT_COMMANDS adds to a list a failed run left: every symbol twice)
  if ! "$NDK/ndk-build.cmd" -j"${JOBS:-6}" NDK_PROJECT_PATH="$src" APP_BUILD_SCRIPT="$src/jni/Android.mk" NDK_APPLICATION_MK="$src/jni/Application.mk" \
      NDK_OUT="$out/obj" NDK_LIBS_OUT="$out/libs" APP_ABI="$ABIS" APP_PLATFORM=android-26 APP_STL=c++_static APP_SHORT_COMMANDS=true \
      APP_LDFLAGS=-Wl,-z,max-page-size=16384 EMUTYPE="$t" > "$ROOT/logs/android/core-$t.log" 2>&1; then
    echo "$t: FAILED (logs/android/core-$t.log)"; fail=1; fi
  for a in $ABIS; do   # (one processor's may be built though the other's failed)
    [ -f "$out/libs/$a/libretro.so" ] || continue
    mkdir -p "$ROOT/build-android/jniLibs/$a"; cp "$out/libs/$a/libretro.so" "$ROOT/build-android/jniLibs/$a/lib$name.so"; echo "$t $a: ok"
  done
done
exit $fail
