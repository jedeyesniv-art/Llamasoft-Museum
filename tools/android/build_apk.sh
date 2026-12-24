#!/usr/bin/env bash
# The whole Android app -> build-android/LlamasoftMuseum.apk (docs/android/ANDROID.md).
#   bash tools/android/build_apk.sh [--phone] [--no-games] [--no-documents]     --phone: 64-bit ARM alone (smaller)
# The cores first, once: bash tools/android/build_cores.sh
set -e
cd "$(dirname "$0")/../.."
abis="arm64-v8a x86_64"; assets=()
for a in "$@"; do case $a in --phone) abis=arm64-v8a;; *) assets+=("$a");; esac; done
bash tools/android/build.sh $abis
python -I tools/android/make_assets.py "${assets[@]}"
export JAVA_HOME=${JAVA_HOME_ANDROID:-C:/Android/jdk} ANDROID_HOME=${ANDROID_HOME:-C:/Android/sdk}
bash android/gradlew -p android --console=plain -q -Pabi="${abis// /,}" assembleRelease
cp android/app/build/outputs/apk/release/app-release.apk build-android/LlamasoftMuseum.apk
ls -la build-android/LlamasoftMuseum.apk
