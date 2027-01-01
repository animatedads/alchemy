#!/bin/sh
# No MVS needed.   ALCHEMY_REPO_ROOT: a clone of animatedads/alchemy (default: the one whose packages/ this folder is in)
H=$(cd "$(dirname "$0")" && pwd); P=$(cd "${ALCHEMY_REPO_ROOT:-$H/../..}/packages" && pwd) || exit 1; E="${AOS_EMULATOR:-$P/ibm_4361_oorexx_v0.4-dev24}"; cd "$H"; bad=0
sh lint.sh || bad=1; export REXX_PATH="$H/src:$E/src:$E/isa:$P/oorexx_terminal_machine_v0.22-candidate23/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.3/src:$P/msqlshim_v0.21.2/src:$P/oorexx_logging_v0.7/src"
rexx tests/test_overlays.rex "$H" "$E" || bad=1; rexx tests/test_patch.rex || bad=1; rexx tests/test_export.rex || bad=1; [ $bad = 0 ] && echo PASS || echo FAIL; exit $bad
