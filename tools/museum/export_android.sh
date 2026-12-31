#!/usr/bin/env bash
# The museum's scripts for the Android app: src/museum exported as the files Godot reads out of the .apk's assets ->
# build-android/museum/assets (android/museum/build.gradle packs them). docs/android/ANDROID.md THE MUSEUM.
set -e
cd "$(dirname "$0")/../.."
G=third_party/godot/Godot_v4.8-stable_win64_console.exe
O=build-android/museum; mkdir -p $O; rm -rf $O/assets $O/museum.zip; mkdir -p $O/assets
"$G" --headless --path src/museum --import > $O/export.log 2>&1 || true
"$G" --headless --path src/museum --export-pack "Windows Desktop" "$(cygpath -m "$PWD/$O/museum.zip")" >> $O/export.log 2>&1
unzip -q $O/museum.zip -d $O/assets; rm $O/museum.zip
[ -f $O/assets/project.binary ] || { echo "the export failed: $O/export.log"; exit 1; }
echo "the museum's scripts: $(find $O/assets -type f | wc -l) files, $(du -sh $O/assets | cut -f1)"
