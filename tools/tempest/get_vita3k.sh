#!/usr/bin/env bash
# The Tempest fold's one fetched source (was the Tempest Collection's tools/get_third_party.sh; SDL now comes from
# tools/get_third_party.sh, with its patch; arcade Tempest's MAME was dropped, owner 2026-12-14):
#   third_party/vita3k-libretro  WizzardSK/vita3k-libretro at 29ad0e79 + our patches (third_party/patches/
#                                tempest-vita3k-libretro), branch llamasoft-vita, with its own submodules (large) -
#                                built with tools/tempest/build_vita3k.bat (needs Strawberry Perl Portable 5.42.3.1
#                                64-bit unzipped to third_party/strawberry).
# Not needed for an ordinary build: the folded-in core is copied in third_party/tempest/cores. Run from Git Bash:
#   bash tools/tempest/get_vita3k.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TP="$ROOT/third_party"
DIR="$TP/vita3k-libretro"
if [ -e "$DIR" ]; then echo "exists, left alone: $DIR"; exit 0; fi
SHA=29ad0e79ec933acb3e1350bdeff5f670a3feb4d8
echo "== $DIR <- WizzardSK/vita3k-libretro @ ${SHA:0:8}"
git init -q "$DIR"
git -C "$DIR" remote add origin https://github.com/WizzardSK/vita3k-libretro
git -C "$DIR" fetch -q --depth 1 origin "$SHA"
git -C "$DIR" checkout -q -b llamasoft-vita FETCH_HEAD
git -C "$DIR" -c user.name=build -c user.email=build@localhost am -q --committer-date-is-author-date \
  "$TP/patches/tempest-vita3k-libretro"/*.patch
echo "   submodules (large)..."
git -C "$DIR" submodule update -q --init --recursive
echo "done"
