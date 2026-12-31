#!/usr/bin/env bash
# The iOS games' host for Android: our touchHLE (third_party/touchhle) -> build-android/jniLibs/<abi>/libtouchhle.so and
# libSDL2.so, with SDL 2's Java half -> build-android/java-sdl2. usage: [FAST=1] build_touchhle.sh <abi> ...
#   FAST=1: a test build, without the long optimisation across all of it at the end
# - SDL 2 beside our SDL 3: both bring Java classes org.libsdl.app.*, so this one's are org.libsdl2.app.*
# - OpenGL 2.1 on the phone's OpenGL ES 2.0: gl4es (third_party/gl4es; touchHLE's src/gl4es.rs)
set -e
cd "$(dirname "$0")/../.."
ROOT=$(pwd -W 2>/dev/null || pwd)
NDK=${ANDROID_HOME:-C:/Android/sdk}/ndk/29.0.14206865
VS="/c/Program Files (x86)/Microsoft Visual Studio/18/BuildTools/Common7/IDE/CommonExtensions/Microsoft/CMake"
export PATH="$HOME/.cargo/bin:$PATH:$VS/CMake/bin:$VS/Ninja"
BIN=$(ls -d "$NDK"/toolchains/llvm/prebuilt/*/bin)
W=$ROOT/build-android/touchhle; mkdir -p "$W"
# (OpenAL Soft's sound driver here let its buffer go when paused and crashed when it went on: a game come back to)
oal=third_party/touchhle/vendor/openal-soft; fix=$ROOT/third_party/patches/openal-soft/0001-opensl-resume-after-a-pause.patch
git -C "$oal" apply --reverse --check "$fix" 2> /dev/null || {
  git -C "$oal" apply "$fix"; touch third_party/touchhle/src/audio/openal_soft_wrapper/build.rs; }   # (cargo does not watch vendor/)
# (cargo's build scripts run on this PC: Microsoft's linker and its libraries, not Git Bash's `link`)
if [ ! -e "$W/msvc.env" ]; then
  printf '@call "C:\\Program Files (x86)\\Microsoft Visual Studio\\18\\BuildTools\\VC\\Auxiliary\\Build\\vcvars64.bat" >nul\r\n@set LIB\r\n@where link.exe\r\n' > "$W/msvc.bat"
  MSYS_NO_PATHCONV=1 cmd /c "$(cygpath -w "$W/msvc.bat")" | tr -d '\r' > "$W/msvc.env"
fi
export LIB="$(sed -n 's/^LIB=//p' "$W/msvc.env")"
export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER="$(grep -m1 'MSVC.*link.exe' "$W/msvc.env")"
if [ ! -e "$W/SDL/.renamed" ]; then
  rm -rf "$W/SDL" build-android/java-sdl2
  cp -r third_party/touchhle/vendor/SDL "$W/SDL"; rm -rf "$W/SDL/.git"
  sed -i 's/org_libsdl_app/org_libsdl2_app/; s#org/libsdl/app/#org/libsdl2/app/#' \
    "$W/SDL/src/core/android/SDL_android.c" "$W/SDL/src/hidapi/android/hid.cpp"
  sed -i 's/ALooper_pollAll(/ALooper_pollOnce(/' "$W/SDL/src/sensor/android/SDL_androidsensor.c"   # (gone from the NDK)
  mkdir -p build-android/java-sdl2/org/libsdl2
  cp -r "$W/SDL/android-project/app/src/main/java/org/libsdl/app" build-android/java-sdl2/org/libsdl2/app
  sed -i 's/org\.libsdl\.app/org.libsdl2.app/g' build-android/java-sdl2/org/libsdl2/app/*.java
  touch "$W/SDL/.renamed"
fi
if [ ! -e "$W/SDL/.offscreen" ]; then   # (the museum's iPad: OpenGL ES with no window)
  sed -i 's/\r$//' "$W/SDL/src/video/SDL_egl.c" "$W/SDL/src/hidapi/android/hid.cpp"
  sed 's/\r$//' third_party/patches/sdl2/0001-android-offscreen-on-the-default-display.patch | patch -d "$W/SDL" -p1 --binary && touch "$W/SDL/.offscreen"
fi
for abi in "$@"; do
  case $abi in arm64-v8a) triple=aarch64-linux-android;; x86_64) triple=x86_64-linux-android;; *) echo "no $abi"; exit 1;; esac
  O=$W/$abi; mkdir -p "$O" "build-android/jniLibs/$abi"
  ndk=(-G Ninja -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-26
       -DCMAKE_BUILD_TYPE=Release -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON -DCMAKE_POLICY_VERSION_MINIMUM=3.5)
  { cmake -S "$W/SDL" -B "$O/SDL" "${ndk[@]}" -DANDROID_STL=c++_static -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TEST=OFF &&
    cmake --build "$O/SDL"; } > "$O/sdl.log" 2>&1 & sdl=$!
  { cmake -S third_party/gl4es -B "$O/gl4es" "${ndk[@]}" -DGL4ES_AS_LIB=ON -DSTATICLIB=ON -DNOX11=ON -DNOEGL=ON -DNO_GBM=ON \
      -DNO_INIT_CONSTRUCTOR=ON -DUSE_ANDROID_LOG=ON -DCMAKE_ARCHIVE_OUTPUT_DIRECTORY="$O/lib" -DCMAKE_C_FLAGS="-w" &&
    cmake --build "$O/gl4es" --target GL; } > "$O/gl4es.log" 2>&1 & gl=$!
  # (what cargo's cmake-built parts, dynarmic and OpenAL Soft, are told; the cmake crate passes no ABI of its own)
  cat > "$O/toolchain.cmake" <<T
set(ANDROID_ABI $abi)
set(ANDROID_PLATFORM android-26)
set(ANDROID_STL c++_static)
set(ANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES ON)
include("$NDK/build/cmake/android.toolchain.cmake")
T
  # (these two by themselves: beside them lies a static libc, which must not get in)
  mkdir -p "$O/lib"; cp "$BIN/../sysroot/usr/lib/$triple/"{libc++_static.a,libc++abi.a} "$O/lib/"
  t=${triple//-/_}; T=${t^^}
  export CMAKE_GENERATOR=Ninja CMAKE_POLICY_VERSION_MINIMUM=3.5 CXXSTDLIB=c++_static GL4ES_DIR="$O/lib" ANDROID_NDK_HOME="$NDK" ANDROID_NDK="$NDK"
  export "CMAKE_TOOLCHAIN_FILE_$t=$O/toolchain.cmake" "CC_$t=$BIN/clang.exe" "CXX_$t=$BIN/clang++.exe" "AR_$t=$BIN/llvm-ar.exe"
  export "CFLAGS_$t=--target=${triple}26" "CXXFLAGS_$t=--target=${triple}26"
  export "CARGO_TARGET_${T}_LINKER=$BIN/clang.exe"
  export "CARGO_TARGET_${T}_RUSTFLAGS=-Clink-arg=--target=${triple}26 -Clink-arg=-Wl,-z,max-page-size=16384 -Clink-arg=-Wl,-Bsymbolic -Lnative=$O/SDL"
  if [ -n "$FAST" ]; then export CARGO_PROFILE_RELEASE_LTO=off CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16; fi
  touchhle() {
    (cd third_party/touchhle && cargo "$@" --release --lib --target "$triple" --target-dir "$W/cargo-$abi" --no-default-features \
      --features touchHLE_openal_soft_wrapper/static) > "$O/cargo.log" 2>&1
  }
  wait $sdl || { grep -E "error|Error" -A6 "$O/sdl.log" | head -40; exit 1; }
  wait $gl || { grep -E "error|Error" -A6 "$O/gl4es.log" | head -40; exit 1; }
  touchhle build || { grep -E "^error|panicked|undefined|CMake Error" -A8 "$O/cargo.log" | head -70; exit 1; }
  "$BIN/llvm-strip.exe" --strip-unneeded -o "build-android/jniLibs/$abi/libtouchhle.so" "$W/cargo-$abi/$triple/release/libtouchHLE.so"
  "$BIN/llvm-strip.exe" --strip-unneeded -o "build-android/jniLibs/$abi/libSDL2.so" "$O/SDL/libSDL2.so"
  ls -la "build-android/jniLibs/$abi/libtouchhle.so"
done
