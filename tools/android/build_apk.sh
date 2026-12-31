#!/usr/bin/env bash
# The whole Android app -> build-android/LlamasoftMuseum.apk (docs/android/ANDROID.md).
#   bash tools/android/build_apk.sh [--phone] [--no-games] [--no-documents] [--release | --test] [--museum]
#   --test: THE TEST COPY, an app of its own beside the release (Museum TEST) -> build-android/LlamasoftMuseumTest.apk
#   --phone: 64-bit ARM alone (smaller). --release: signed with the release key (it must be there: ANDROID.md THE KEY)
#   and copied to dist/LlamasoftMuseum-<version>.apk for the GitHub release.
#   --museum: with the 3D museum's program (its files are fetched by the app: their list first, tools/museum/phone_files.py)
# The cores first, once: bash tools/android/build_cores.sh
set -e
cd "$(dirname "$0")/../.."
abis="arm64-v8a x86_64"; assets=(); release=; test=; museum=
for a in "$@"; do case $a in --phone) abis=arm64-v8a;; --release) release=1;; --test) test=1;; --museum) museum=1;; *) assets+=("$a");; esac; done
if [ -n "$release" ] && [ -n "$test" ]; then echo "--release or --test, not both"; exit 1; fi
keyfile=${LLAMASOFT_ANDROID_KEY:-C:/Android/keys/llamasoftmuseum.properties}
if [ -n "$release" ] && [ ! -f "$keyfile" ]; then echo "no release key: $keyfile (docs/android/ANDROID.md THE KEY)"; exit 1; fi
list=build-android/museum/list/museum_files.tsv
if [ -n "$museum" ] && [ ! -f "$list" ]; then echo "no list of the museum's files: python -I tools/museum/phone_files.py"; exit 1; fi
bash tools/android/build.sh $abis
if [ -n "$museum" ]; then bash tools/museum/export_android.sh; fi
python -I tools/android/make_assets.py "${assets[@]}" ${museum:+--museum}
export JAVA_HOME=${JAVA_HOME_ANDROID:-C:/Android/jdk} ANDROID_HOME=${ANDROID_HOME:-C:/Android/sdk}
bash android/gradlew -p android --console=plain -q -Pabi="${abis// /,}" ${test:+-PtestApp} ${museum:+-Pmuseum} assembleRelease
apk=build-android/LlamasoftMuseum${test:+Test}.apk
cp android/app/build/outputs/apk/release/app-release.apk "$apk"
ls -la "$apk"
if [ -n "$release" ]; then
  version=$(sed -n 's/^project(LlamasoftMuseum VERSION \([0-9.]*\).*/\1/p' CMakeLists.txt)
  mkdir -p dist; cp build-android/LlamasoftMuseum.apk "dist/LlamasoftMuseum-$version.apk"
  ls -la "dist/LlamasoftMuseum-$version.apk"
  python -I tools/release_manifest.py apk "dist/LlamasoftMuseum-$version.apk" "$version" "dist/v$version"   # (the app's updater)
fi
