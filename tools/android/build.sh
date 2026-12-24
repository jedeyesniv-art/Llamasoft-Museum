#!/usr/bin/env bash
# The Android programs (android/CMakeLists.txt) -> build-android/jniLibs/<abi>/. usage: build.sh [abi ...] (default: both)
set -e
cd "$(dirname "$0")/../.."
SDK=${ANDROID_HOME:-C:/Android/sdk}
NDK=$SDK/ndk/27.2.12479018
VS="/c/Program Files (x86)/Microsoft Visual Studio/18/BuildTools/Common7/IDE/CommonExtensions/Microsoft/CMake"
export PATH="$PATH:$VS/CMake/bin:$VS/Ninja"
abis=("$@"); [ $# -gt 0 ] || abis=(arm64-v8a x86_64)
strip=$(ls "$NDK"/toolchains/llvm/prebuilt/*/bin/llvm-strip*)
for abi in "${abis[@]}"; do
  out=build-android/native/$abi
  cmake -S android -B "$out" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-26 -DANDROID_STL=c++_static -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_EXPORT_COMPILE_COMMANDS=ON > "$out.configure.log" 2>&1 || { mkdir -p "$out"; tail -30 "$out.configure.log"; exit 1; }
  cmake --build "$out" --target retro8 launcher -- -k 0
  mkdir -p "build-android/jniLibs/$abi"
  for p in retro8 launcher; do "$strip" --strip-unneeded -o "build-android/jniLibs/$abi/lib$p.so" "$out/lib$p.so"; done
done
