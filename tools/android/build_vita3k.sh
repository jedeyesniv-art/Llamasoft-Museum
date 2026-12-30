#!/usr/bin/env bash
# TxK's Vita3K core for Android -> build-android/jniLibs/<abi>/libvita3k.so, as its own CI builds it (third_party/
# vita3k-libretro/.github/workflows/libretro.yml): the NDK, with OpenSSL, curl and Boost from vcpkg (fetched here, into
# build-android/vcpkg). The source: tools/tempest/get_vita3k.sh. usage: build_vita3k.sh [abi ...] (default: both)
set -e
cd "$(dirname "$0")/../.."
ROOT=$(pwd -W 2>/dev/null || pwd)
SDK=${ANDROID_HOME:-C:/Android/sdk}
export ANDROID_NDK_HOME=$SDK/ndk/29.0.14206865
VS="/c/Program Files (x86)/Microsoft Visual Studio/18/BuildTools/Common7/IDE/CommonExtensions/Microsoft/CMake"
export PATH="$PATH:$VS/CMake/bin:$VS/Ninja"
export VCPKG_ROOT=$ROOT/build-android/vcpkg VCPKG_DISABLE_METRICS=1 CMAKE_POLICY_VERSION_MINIMUM=3.5
SRC=third_party/vita3k-libretro
[ -e "$SRC" ] || bash tools/tempest/get_vita3k.sh
if [ ! -e "$VCPKG_ROOT/vcpkg.exe" ] && [ ! -e "$VCPKG_ROOT/vcpkg" ]; then
  [ -e "$VCPKG_ROOT/.git" ] || git clone -q https://github.com/microsoft/vcpkg "$VCPKG_ROOT"
  if [ -e /c/Windows ]; then "$VCPKG_ROOT/bootstrap-vcpkg.bat" -disableMetrics; else "$VCPKG_ROOT/bootstrap-vcpkg.sh" -disableMetrics; fi
fi
# (its own triplets, the release halves alone)
mkdir -p build-android/vcpkg-triplets
for t in arm64-android x64-android; do
  cp "$VCPKG_ROOT/triplets/$t.cmake" build-android/vcpkg-triplets/ 2>/dev/null || cp "$VCPKG_ROOT/triplets/community/$t.cmake" build-android/vcpkg-triplets/
  printf '\nset(VCPKG_BUILD_TYPE release)\n' >> build-android/vcpkg-triplets/$t.cmake
done
strip=$(ls "$ANDROID_NDK_HOME"/toolchains/llvm/prebuilt/*/bin/llvm-strip*)
abis=("$@"); [ $# -gt 0 ] || abis=(arm64-v8a x86_64)
for abi in "${abis[@]}"; do
  out=build-android/vita3k/$abi; mkdir -p "$out" "build-android/jniLibs/$abi"
  [ -e "$out/build.ninja" ] || cmake -S "$SRC" -B "$out" -G Ninja -DCMAKE_SYSTEM_NAME=Android -DANDROID_ABI="$abi" \
    -DANDROID_PLATFORM=android-28 -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON -DCMAKE_BUILD_TYPE=Release -DBUILD_LIBRETRO=ON \
    -DVCPKG_OVERLAY_TRIPLETS="$ROOT/build-android/vcpkg-triplets" > "$out/configure.log" 2>&1 || { tail -40 "$out/configure.log"; exit 1; }
  cmake --build "$out" --target vita3k_libretro
  "$strip" --strip-unneeded -o "build-android/jniLibs/$abi/libvita3k.so" "$out/lib/vita3k_libretro.so"
  ls -la "build-android/jniLibs/$abi/libvita3k.so"
done
