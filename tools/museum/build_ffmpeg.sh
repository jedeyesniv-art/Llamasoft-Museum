#!/usr/bin/env bash
# FFmpeg cut down to what the museum's film player reads (src/filmbox): film files' containers, their pictures, sound and
# subtitles - nothing that writes, nothing from a network. LGPL 2.1 (no --enable-gpl). Sources: tools/get_third_party.sh.
#   bash tools/museum/build_ffmpeg.sh        from a shell with Visual Studio's x64 environment (cl, INCLUDE, LIB)
#   MAKE=, NASM_DIR=                         GNU make and NASM (default: third_party/strawberry's, or C:\Tempest2k's)
# -> third_party/ffmpeg/out-win64/{include,lib}: static libraries, for cmake/filmbox.cmake.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$ROOT/third_party/ffmpeg"
[ -x "$SRC/configure" ] || { echo "no $SRC: bash tools/get_third_party.sh"; exit 1; }
for s in "$ROOT/third_party/strawberry" /c/Tempest2k/third_party/strawberry; do
  [ -e "$s/c/bin/gmake.exe" ] && { : "${MAKE:=$s/c/bin/gmake.exe}"; : "${NASM_DIR:=$s/c/bin}"; break; }
done
command -v cl >/dev/null || { echo "no cl: run it inside Visual Studio's x64 environment"; exit 1; }
# (cl's own folder first: Git's link.exe is another program; NASM alone, not Strawberry's gcc beside it)
TOOLS="$SRC/out-win64/tools"; mkdir -p "$TOOLS" "$SRC/out-win64/tmp"
cp -u "$NASM_DIR/nasm.exe" "$TOOLS/"
export PATH="$(dirname "$(command -v cl)"):$TOOLS:$PATH" TMPDIR="$SRC/out-win64/tmp"
cd "$SRC"   # (built in its own folder: out of it, configure writes /c/... paths no Windows make knows)
if [ ! -f ffbuild/config.mak ]; then
  ./configure --toolchain=msvc --arch=x86_64 --target-os=win64 --prefix=out-win64 --disable-everything --disable-autodetect \
    --disable-programs --disable-doc --disable-network --disable-avdevice --disable-avfilter --disable-encoders \
    --disable-muxers --disable-debug --enable-static --disable-shared --extra-cflags=-MT \
    --enable-protocol=file \
    --enable-demuxer=matroska,mov,avi,mpegts,mpegps,ogg,srt,ass \
    --enable-decoder=hevc,h264,vp8,vp9,mpeg4,msmpeg4v3,mpeg2video,mpeg1video,theora \
    --enable-decoder=aac,aac_latm,mp3,mp2,ac3,eac3,dca,opus,vorbis,flac,alac,pcm_s16le,pcm_s16be,pcm_s24le,pcm_s32le,pcm_f32le \
    --enable-decoder=subrip,srt,ass,ssa,movtext,webvtt,text \
    --enable-parser=hevc,h264,vp8,vp9,mpeg4video,mpegvideo,aac,aac_latm,mpegaudio,ac3,dca,opus,vorbis,flac
fi
# (the libraries' lists of objects written by make itself: too long for a command line)
sed -i 's|^\t$(Q)echo $^ > $@.objs|\t$(file >$@.objs,$^)|' ffbuild/library.mak
# (a build made once: no lists of which header each file uses - their awk lines don't survive a Windows make)
"$MAKE" SHELL=/usr/bin/sh -j"$(nproc)" CCDEP= CXXDEP= ASDEP= HOSTCCDEP= install-libs install-headers
