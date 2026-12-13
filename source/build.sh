#!/usr/bin/env bash
# Builds mod/version.dll (DOW4 DX12 fix) with llvm-mingw from the DOW apps folder.
set -euo pipefail
CXX="${CXX:-x86_64-w64-mingw32-g++}"  # any x86_64 mingw-w64 g++ (e.g. llvm-mingw)
cd "$(dirname "$0")"
echo "[1/2] compiling"
"$CXX" -O2 -shared -static -s -Wl,--no-insert-timestamp -o version.dll dx12fix.cpp version.def -Wall
echo "[2/2] exports:"
objdump -p version.dll | awk '/Export Table/{f=1} f&&/^\t +[0-9]+/{print "   ",$NF}' | head -20
ls -la version.dll
