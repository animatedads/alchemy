#!/bin/sh
# Rebuilds app.res and app.dll from app.rc, and (v0.2) images.res and
# images.dll from images.rc and the pictures make_images.rex writes.  Needs
# ooRexx, llvm-rc and lld-link (LLVM 18 was used).  The built files are
# committed, so the tests do not need LLVM.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 2026-11-14; images 2026-12-09.
set -eu
cd "$(dirname "$0")"
INC=${WIN_SDK_INCLUDE:-$(pwd)/include}
llvm-rc /nologo /C 65001 /I "$INC" /FO app.res app.rc
lld-link /nologo /dll /noentry /machine:x64 /out:app.dll app.res
rexx make_images.rex
llvm-rc /nologo /FO images.res images.rc
lld-link /nologo /Brepro /dll /noentry /machine:x64 /out:images.dll images.res
rm -f app.lib images.lib
sha256sum app.rc app.res app.dll images.rc pic.bmp app.ico point.cur images.res images.dll > SHA256SUMS
