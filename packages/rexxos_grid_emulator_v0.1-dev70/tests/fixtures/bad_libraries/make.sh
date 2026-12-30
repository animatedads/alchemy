#!/bin/sh
# make.sh OUT: libraries a guest must never be given.  Claude (Opus 5.6), 24 Dec 2026.
cd "$1"; F="-shared -fPIC -nostdlib -Wl,--hash-style=sysv,--build-id=none -x c"
echo 'extern int puts(const char*); int RexxGetPackage(void){return puts("x");}' | gcc $F -fno-builtin -Wl,--unresolved-symbols=ignore-all -o import.so -
echo '__attribute__((constructor)) void f(void){} int RexxGetPackage(void){return 1;}' | gcc $F -o ctor.so -
echo 'int other(void){return 1;}' | gcc $F -o nopkg.so -
