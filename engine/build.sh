#!/bin/sh
# usage: build.sh <lua folder> <output.exe> [DEV]
set -e; cd "$(dirname "$0")"; python3 bundle.py "$1" > bundle.h
[ -f icon.o ] || { python3 icon.py "$1"; x86_64-w64-mingw32-windres icon.rc icon.o; }
[ "$3" = DEV ] && F="-DDEV -mconsole" || F="-mwindows"
x86_64-w64-mingw32-gcc -O2 -fstack-protector-strong -D_FORTIFY_SOURCE=2 -s -static $F -ILuaJIT/src -I. host.c icon.o LuaJIT/src/libluajit.a -o "$2" -lgdi32 -luser32 -lshell32 -lshlwapi -lole32 -lws2_32
