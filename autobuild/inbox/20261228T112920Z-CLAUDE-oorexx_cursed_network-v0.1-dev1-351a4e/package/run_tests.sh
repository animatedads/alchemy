#!/bin/sh
# ALCHEMY_REPO_ROOT: a clone of animatedads/alchemy.  About three minutes.  No MVS needed: a PC stands in for it.
cd "$(dirname "$0")"; P="${ALCHEMY_REPO_ROOT:-$(cd ../.. && pwd)}/packages"; bad=0
W="$P/oorexx_cisco_switch_v2.9"; E="${S370:-$P/ibm_4361_oorexx_v0.4-dev14}"
for d in "$W" "$E" "$P/oorexx_terminal_machine_v0.22-candidate23" "$P/alchemy_objects_v0.8" "$P/oorexx_crypto_v0.8.3" "$P/msqlshim_v0.21.2"; do [ -d "$d" ] || { echo "FAIL: missing $d"; exit 1; }; done
export REXX_PATH="$PWD/src:$W/src:$E/src:$E/isa:$P/oorexx_terminal_machine_v0.22-candidate23/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.3/src:$P/msqlshim_v0.21.2/src:$REXX_PATH"
echo "1 compiles, and the pitfalls"; ALCHEMY_REPO_ROOT="$P/.." sh lint.sh || bad=1
echo "2 the lab"; rexx tests/test_lab.rex || bad=1
echo "3 every curse: before, cursed, taken back, repaired"; rexx tests/test_curses.rex || bad=1
[ $bad = 0 ] && echo "PASS" || echo "FAIL"; exit $bad
