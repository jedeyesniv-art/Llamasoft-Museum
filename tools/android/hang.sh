#!/bin/bash
# hang.sh [program] - the threads a locked program wrote down on the phone (src/android/hangwatch.cpp), fetched and with
# the functions' names. APP=org.llamasoftmuseum.test for the test copy; FILE=... for one already here.
cd "$(dirname "$0")/../.."; source tools/android/phone.sh
prog=${1:-txk}; out=logs/android/hang-$prog.txt; mkdir -p logs/android
if [ -n "$FILE" ]; then cp "$FILE" "$out"; else "$ADB" pull "$DATA/hang-$prog.txt" "$out" || exit 1; fi
abi=${ABI:-arm64-v8a}; sym=$(ls /c/Android/sdk/ndk/29*/toolchains/llvm/prebuilt/*/bin/llvm-symbolizer* | head -1); sym=$(cygpath -w "$sym" 2>/dev/null || echo "$sym")
python -I - "$out" "$sym" build-android/vita3k/$abi/lib/vita3k_libretro.so build-android/native/$abi <<'PY'
import os, re, subprocess, sys
out, sym, core, native = sys.argv[1:]
lines = open(out, encoding='utf-8', errors='replace').read().splitlines()
want = {}
for l in lines:
    m = re.match(r'  (lib\w+\.so)\+0x([0-9a-f]+)', l)
    if m:
        so = core if m[1] == 'libvita3k.so' else os.path.join(native, m[1])
        if os.path.exists(so): want.setdefault(so, set()).add(m[2])
name = {}
for so, at in want.items():
    at = sorted(at)
    r = subprocess.run([sym, '--obj=' + so, '-f', '-C', '-p', '--no-inlines'], input='\n'.join('0x' + a for a in at), capture_output=True, text=True)
    for a, n in zip(at, [x for x in r.stdout.split('\n') if x.strip()]): name[os.path.basename(so).replace('vita3k_libretro', 'libvita3k'), a] = n
for l in lines:
    m = re.match(r'  (lib\w+\.so)\+0x([0-9a-f]+)', l)
    print(('  %s %s' % (m[1], name[m[1], m[2]]))[:230] if m and (m[1], m[2]) in name else l)
PY
