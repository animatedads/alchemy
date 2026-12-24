#!/bin/sh
# check.sh: the shipped library is the one recorded, is closed, and gives the published answers; and so does one built here.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.
set -e
H=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d); trap 'rm -rf "${T:?}"' EXIT
(cd "$H/lib" && sha256sum -c SHA256SUMS)
LC_ALL=C readelf -dW "$H/lib/umicrypto.so" > "$T/d"; LC_ALL=C readelf -rW "$H/lib/umicrypto.so" > "$T/r"; LC_ALL=C readelf --dyn-syms -W "$H/lib/umicrypto.so" > "$T/s"
if grep -qE 'NEEDED|INIT|FINI|TEXTREL' "$T/d"; then echo "FAIL needs something"; exit 1; fi
if grep 'R_X86_64' "$T/r" | grep -qv 'R_X86_64_RELATIVE'; then echo "FAIL a relocation that is not relative"; exit 1; fi
[ "$(grep -c 'FUNC.*GLOBAL' "$T/s")" = 1 ] && grep -q RexxGetPackage "$T/s" || { echo "FAIL its exports"; exit 1; }
LC_ALL=C readelf -lW "$H/lib/umicrypto.so" | grep GNU_STACK | grep -q " RW " || { echo "FAIL it asks for an executable stack"; exit 1; }
echo "PASS closed: no import, relative relocations only, one export"
run() { mkdir "$T/$2"; cp "$1" "$T/$2/libumicrypto.so"; echo "== $2"; REXX_PATH="$H/src${REXX_PATH:+:$REXX_PATH}" LD_LIBRARY_PATH="$T/$2${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" rexx "$H/tests/test_vectors.rex" || { echo "-- the loader on it:"; LD_DEBUG=files,libs LD_LIBRARY_PATH="$T/$2:${LD_LIBRARY_PATH:-}" rexx "$H/tests/test_vectors.rex" 2>&1 | grep -a umicrypto | head -12; exit 1; }; }
run "$H/lib/umicrypto.so" shipped
I=""; R=$(dirname "$(readlink -f "$(command -v rexx)")")
for d in "$R/../include" /usr/local/include /usr/include /opt/oorexx/include; do if [ -f "$d/oorexxapi.h" ]; then I=$d; break; fi; done
if [ -n "$I" ] && command -v g++ >/dev/null; then sh "$H/src/build.sh" "$I" "$T/built.so"; run "$T/built.so" built; cmp -s "$T/built.so" "$H/lib/umicrypto.so" && echo "the built one is the shipped one, byte for byte" || echo "built with another compiler: other bytes, the same answers"
else echo "SKIP building it here: no g++ or no oorexxapi.h"; fi
echo "RESULT PASS"
