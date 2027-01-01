#!/bin/sh
# Brings each package that bin/first.txt, bin/env.sh and integration.json name, and
# those that the cage itself names, from main. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
H=${DESK_HOME:-/home/claude}; W=$H/oorexx_virtual_ad; S=$H/alchemy-send; R=$H/alchemy
get() { [ -d "$R/packages/$1" ] && return 0; ( cd "$S" && git archive origin/main "packages/$1" | tar -x -C "$R" ) && echo "brought $1" || echo "MISSING $1"; }
names() { cat "$@" 2>/dev/null | grep -o '\(oorexx\|nosqlserver\|mssqlshim\|msqlshim\|runtime\|alchemy_objects\|wire\)[A-Za-z0-9_]*\(_v[0-9][A-Za-z0-9._-]*\)\{0,1\}' | grep '_v[0-9]\|oorexx_ldap_identity' | sed 's/[.]$//' | sort -u; }
mkdir -p "$R/packages"; get oorexx_logging_v0.7
for p in $(cat "$W/bin/first.txt" | cut -d/ -f1 | sort -u) $(names "$W/bin/env.sh" "$W/integration.json" | grep -v virtual_ad); do get "$p"; done
C=$R/packages/$(grep -o "oorexx_steel_cage_v[A-Za-z0-9._-]*" "$W/bin/env.sh" | head -1)
for p in $(cut -d/ -f1 "$C/bin/needs.txt" | grep -v '^#' | sort -u); do get "$p"; done
