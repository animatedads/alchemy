#!/bin/bash
# capitals.sh FOLDER: a class file under its name in capitals too.
# ::requires ooDialog.cls without quotes asks for OODIALOG.CLS, which Windows finds and a
# phone does not.  Each such file only requires the real one, so that it is loaded once.
# Made here, not kept in the package: two names that differ by case alone cannot stand side
# by side in a folder on Windows.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
set -e
cd "$1"
for real in *.cls; do
  loud=$(echo "$real" | tr a-z A-Z)
  [ -e "$loud" ] || printf '::requires "%s"\n' "$real" > "$loud"
done
