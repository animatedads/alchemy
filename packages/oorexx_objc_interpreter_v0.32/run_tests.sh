#!/bin/bash
# run_tests.sh [all] -- the checks that need ooRexx alone. Without "all" the three long ones are left out (journal, sweep and
# one_text over everything), so that autobuild's queue is not held up: about 6 minutes instead of 45. All were run before the package was made.
cd "$(dirname "$0")"; export REXX_PATH=$PWD${REXX_PATH:+:$REXX_PATH}; bad=0
for t in run projects horrors tools selectors programs web replay faults clock; do rexx tests/$t.rex || bad=1; done
if [ "$1" = all ]; then for t in sweep journal one_text; do rexx tests/$t.rex || bad=1; done; else rexx tests/one_text.rex same replay notes refuse || bad=1; fi
REXX_PATH=$REXX_PATH:$PWD/connectors rexx tests/library.rex || bad=1
if [ "$1" = all ] || [ -z "$GRID_UMI_NATIVE" ]; then rexx tests/native.rex || bad=1; fi
Q=$ALCHEMY_REPO_ROOT/packages; X=$Q/oorexx_rexxmas_connector_openssl_v0.1/src
[ -f "$X/RexxmasOpenSslConnector.cls" ] && [ -f "$Q/oorexx_crypto_v0.8.7/src/crypto.cls" ] && { REXX_PATH=$REXX_PATH:$PWD/connectors:$X:$Q/oorexx_crypto_v0.8.7/src rexx tests/openssl.rex || bad=1; }
P=$ALCHEMY_REPO_ROOT/packages/oorexx_slam_bostoncrab_v0.59/tests/rexx_pitfalls.rex
[ -f "$P" ] && { rexx "$P" *.cls bin/*.rex tests/*.rex || bad=1; }
[ $bad = 0 ] && echo PASS || echo FAIL; exit $bad
