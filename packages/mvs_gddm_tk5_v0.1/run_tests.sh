#!/bin/sh
# Static checks only: assembling/running needs TK5 on Hercules, which
# Autobuild does not provide. Live evidence is in README/GDDM-DESIGN.
set -e
for e in FSINIT FSTERM GSCLR GSMOVE GSLINE GSCOL GSCHAR GSWAIT GSSEG GSSEND; do
  grep -q "ENTRY $e" mvs/GDDM370.asm || grep -q "$e" mvs/GDDM370.asm
done
test -s tests/gddmtest.hex
grep -q "GDDM ON TK5 LIVE" tests/text.txt
echo "PASS gddm static checks"
