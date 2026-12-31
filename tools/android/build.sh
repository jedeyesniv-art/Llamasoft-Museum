#!/usr/bin/env bash
# The Android programs (android/CMakeLists.txt) -> build-android/jniLibs/<abi>/. usage: build.sh [abi ...] (default: both)
set -e
cd "$(dirname "$0")/../.."
SDK=${ANDROID_HOME:-C:/Android/sdk}
NDK=$SDK/ndk/29.0.14206865   # (29: its clang knows #embed)
VS="/c/Program Files (x86)/Microsoft Visual Studio/18/BuildTools/Common7/IDE/CommonExtensions/Microsoft/CMake"
export PATH="$PATH:$VS/CMake/bin:$VS/Ninja"
programs=(exhibit museum_mem musicbox launcher retro8 pocketpc llamatron d2k sgr psychedelia colourspace vlm vlm2 neon tripatron t2k t2k_native t3k txk)
abis=("$@"); [ $# -gt 0 ] || abis=(arm64-v8a x86_64)
strip=$(ls "$NDK"/toolchains/llvm/prebuilt/*/bin/llvm-strip*)
port() {   # <our name> <its folder> <its target>
  local b=$out-$1
  cmake -S "$2" -B "$b" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-26 -DANDROID_STL=c++_static -DCMAKE_BUILD_TYPE=Release \
    -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON -DBUILD_TESTING=OFF -DNEON_BUILD_CHECKS=OFF -DGRR_BUILD_CHECKS=OFF \
    -DMINOS_BUILD_CHECKS=OFF -DDEFLEX_BUILD_CHECKS=OFF -DMINO_LIVE_WIDGETS=ON -DMINO_WIDGET_RENDERER=ON \
    -DPython3_EXECUTABLE="$(python -c 'import sys; print(sys.executable.replace(chr(92), "/"))')" \
    -DSDL3_SOURCE_DIR="$PWD/third_party/SDL" -DGRPP_MUSEUM_SRC="$(cygpath -m "$PWD/src")" > "$b.configure.log" 2>&1 || { tail -30 "$b.configure.log"; exit 1; }
  cmake --build "$b" --target "$3"
  "$strip" --strip-unneeded -o "build-android/jniLibs/$abi/lib$1.so" "$b/libmain.so"
}
for abi in "${abis[@]}"; do
  out=build-android/native/$abi; mkdir -p build-android/native
  cmake -S android -B "$out" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-26 -DANDROID_STL=c++_static -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_EXPORT_COMPILE_COMMANDS=ON > "$out.configure.log" 2>&1 || { mkdir -p "$out"; tail -30 "$out.configure.log"; exit 1; }
  cmake --build "$out" --target "${programs[@]}" -- -k 0
  mkdir -p "build-android/jniLibs/$abi"
  # Frogacuda's Gridrunner++, by its own CMakeLists.txt, with its libSDL3.so (PortActivity.java)
  port grpp_enhanced third_party/grpp grpp_app
  "$strip" --strip-unneeded -o "build-android/jniLibs/$abi/libSDL3.so" "$out-grpp_enhanced/SDL3/libSDL3.so"
  for p in "${programs[@]}"; do "$strip" --strip-unneeded -o "build-android/jniLibs/$abi/lib$p.so" "$out/lib$p.so"; done
done
bash tools/android/build_touchhle.sh "${abis[@]}"   # the iOS games' host
