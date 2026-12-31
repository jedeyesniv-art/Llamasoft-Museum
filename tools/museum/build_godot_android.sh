#!/usr/bin/env bash
# Godot's Android library with our patch (third_party/patches/godot: 800 MB less memory, its compiled shaders kept between starts), put into a copy of the official .aar:
#   bash tools/museum/build_godot_android.sh     (once; ~15 minutes) -> third_party/godot/android/godot-lib.llamasoft.aar
# android/app and android/museum take that one when it is there. NDK 29.0.14206865 (sdkmanager), Python.
set -e
cd "$(dirname "$0")/../.."
SRC=third_party/godot/src SC=build-android/scons
export ANDROID_HOME=${ANDROID_HOME:-C:/Android/sdk}
if [ ! -d $SRC ]; then
  git clone -q --depth 1 --branch 4.8-stable https://github.com/godotengine/godot $SRC
  git -C $SRC -c user.name=build -c user.email=build@localhost am -q "$PWD"/third_party/patches/godot/*.patch
fi
[ -d $SC ] || { python -m venv $SC; $SC/Scripts/python -m pip -q install scons; }
S=$PWD/$SC/Scripts
( cd $SRC
  [ -f thirdparty/swappy-frame-pacing/arm64-v8a/libswappy_static.a ] || "$S/python" misc/scripts/install_swappy_android.py
  "$S/scons" platform=android target=template_release arch=arm64 production=yes swappy=yes -j${JOBS:-12} )
python -I - <<'P'
import glob, zipfile, os
a, b = 'third_party/godot/android/godot-lib.4.8.stable.template_release.aar', 'third_party/godot/android/godot-lib.llamasoft.aar'
so = [p for p in glob.glob('third_party/godot/src/platform/android/java/lib/libs/release/arm64-v8a/libgodot_android.so')]
with zipfile.ZipFile(a) as i, zipfile.ZipFile(b + '.new', 'w', zipfile.ZIP_DEFLATED) as o:
    for e in i.infolist(): o.writestr(e, open(so[0], 'rb').read() if e.filename == 'jni/arm64-v8a/libgodot_android.so' else i.read(e))
os.replace(b + '.new', b)
print(b, os.path.getsize(so[0]))
P
